/* 
Next up: hub-and-spoke networking. Start with one Terraform change:
 create vnet-hub-dev (10.10.0.0/16) and its management subnet snet-mgmt-dev (10.10.1.0/24) in hub-network.tf. 
 Your existing Inventory VNet (10.0.0.0/24) will be the first spoke.

For this step, check that terraform plan adds the hub VNet and subnet. Peering the two VNets comes next.

Once both peerings show Connected, the next step is to prove that traffic can cross from the hub to the Inventory spoke.
1. Create a small test VM, vm-hub-test-dev, in the hub’s snet-mgmt-dev subnet. It can have a private IP only.
2. On that hub VM, open Run Command → RunPowerShellScript and run the command below. Use 10.0.0.5 if it’s still the private IP of vm-inv-dev-01.

*/
resource "azurerm_virtual_network" "hub_vnet" {
  name                = "hub-vnet"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  address_space       = ["10.10.0.0/16"]
  #   dns_servers         = ["10.0.0.4", "10.0.0.5"]

  tags = local.common_tags

}
resource "azurerm_subnet" "hub_vnet" {
  name                 = "snet-mgmt-dev"
  resource_group_name  = azurerm_resource_group.rg-inventory-dev.name
  virtual_network_name = azurerm_virtual_network.hub_vnet.name
  address_prefixes     = ["10.10.1.0/24"]

}
resource "azurerm_network_security_group" "sg_hub_vnet" {
  name                = "sg-hub-vnet"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
}

resource "azurerm_virtual_network_peering" "hub_to_inventory" {
  name                      = "peer-hub-to-inventory"
  resource_group_name       = azurerm_resource_group.rg-inventory-dev.name
  virtual_network_name      = azurerm_virtual_network.hub_vnet.name
  remote_virtual_network_id = azurerm_virtual_network.vnet-inventory-dev.id
}
