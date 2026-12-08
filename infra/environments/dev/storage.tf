


resource "azurerm_storage_account" "storage_account" {
  name                            = "inventorystrgacct"
  resource_group_name             = azurerm_resource_group.rg-inventory-dev.name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  allow_nested_items_to_be_public = true
}

resource "azurerm_storage_container" "inventory_container" {
  name                  = "inventorystrgacct-container"
  storage_account_id    = azurerm_storage_account.storage_account.id
  container_access_type = "blob"
}


resource "azurerm_storage_blob" "storage_blob" {
  name                 = "sample.pdf"
  storage_container_id = azurerm_storage_container.inventory_container.id
  type                 = "Block"                              # Standard type for files [1.2.1]
  source               = "${path.module}/sample.pdf"          # Local file path [1.2.1, 1.2.7]
  content_type         = "application/pdf"                    # MIME type for proper rendering [1.2.1, 1.2.7]
  content_md5          = filemd5("${path.module}/sample.pdf") # Tracks file changes [1.2.1, 1.2.11]
}

resource "azurerm_private_dns_zone" "sa_private_dns" {
  name                = "privatelink.blob.core.windows.net"
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name


}

resource "azurerm_private_dns_zone_virtual_network_link" "sa_inventory_dns_vlink" {
  name                 = "sa_inventory_dns_vlink"
  private_dns_zone_id  = azurerm_private_dns_zone.sa_private_dns.id
  virtual_network_id   = azurerm_virtual_network.vnet-inventory-dev.id
  registration_enabled = false
  resolution_policy    = "Default"
}


resource "azurerm_private_endpoint" "sa_pe" {
  name                = "sa_pe"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  subnet_id           = azurerm_subnet.subnet2.id

  private_service_connection {
    name                           = "sa-privateserviceconnection"
    private_connection_resource_id = azurerm_storage_account.storage_account.id
    is_manual_connection           = false
    subresource_names              = ["blob"]
  }
  private_dns_zone_group {
    name                 = "blob-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.sa_private_dns.id]
  }
}
resource "azurerm_role_assignment" "sa_rbac" {
  for_each             = local.vm_instances
  scope                = azurerm_storage_container.inventory_container.id
  role_definition_name = "Storage Blob Data Reader"
  principal_id         = azurerm_windows_virtual_machine.vm_iis[each.key].identity[0].principal_id

}
/*
now create PE, private dns, vnet link , rbac
But in this order DNS--> vnet link -->PE(containd th private connection and private dns zone gropu)
*/