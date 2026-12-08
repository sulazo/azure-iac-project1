

data "azurerm_client_config" "current" {}


resource "azurerm_key_vault" "inventory-Kv" {

  name                       = "kv-shola-inventory-dev"
  location                   = var.location
  resource_group_name        = azurerm_resource_group.rg-inventory-dev.name
  rbac_authorization_enabled = true
  # enabled_for_disk_encryption = true (used for azure disk encrption not needed here)
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  soft_delete_retention_days    = 7
  purge_protection_enabled      = false
  public_network_access_enabled = false
  sku_name                      = "standard"

}


resource "azurerm_private_dns_zone" "kv_private_dns" {
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name


}
resource "azurerm_private_dns_zone_virtual_network_link" "inventory_dns_vlink" {
  name                 = "inventory_dns_vlink"
  private_dns_zone_id  = azurerm_private_dns_zone.kv_private_dns.id
  virtual_network_id   = azurerm_virtual_network.vnet-inventory-dev.id
  registration_enabled = false
  resolution_policy    = "Default"
}

resource "azurerm_private_endpoint" "private_endpoint" {
  name                = "pe-keyvault-inventory"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  subnet_id           = azurerm_subnet.subnet2.id

  private_service_connection {
    name                           = "kv-private-psl"
    private_connection_resource_id = azurerm_key_vault.inventory-Kv.id
    is_manual_connection           = false
    subresource_names              = ["vault"]
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [azurerm_private_dns_zone.kv_private_dns.id]
  }
}

resource "azurerm_role_assignment" "vm_kv_rbac" {
  for_each             = local.vm_instances
  scope                = azurerm_key_vault.inventory-Kv.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_windows_virtual_machine.vm_iis[each.key].identity[0].principal_id

}
