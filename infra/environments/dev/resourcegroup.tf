
resource "azurerm_resource_group" "rg-inventory-dev" {
  name     = "rg-inventory-dev"
  location = var.location
}