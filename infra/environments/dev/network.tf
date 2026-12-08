
resource "azurerm_virtual_network" "vnet-inventory-dev" {
  name                = "vnet-inventory-dev"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  address_space       = ["10.0.0.0/24"]
  #   dns_servers         = ["10.0.0.4", "10.0.0.5"]


}

resource "azurerm_subnet" "snet-iis" {
  name                 = "snet-iis"
  resource_group_name  = azurerm_resource_group.rg-inventory-dev.name
  virtual_network_name = azurerm_virtual_network.vnet-inventory-dev.name
  address_prefixes     = ["10.0.0.0/26"]
}

resource "azurerm_subnet" "subnet2" {
  name                 = "subnet2"
  resource_group_name  = azurerm_resource_group.rg-inventory-dev.name
  virtual_network_name = azurerm_virtual_network.vnet-inventory-dev.name
  address_prefixes     = ["10.0.0.64/26"]
}


###########################################################App Gateway subnet
resource "azurerm_subnet" "agwsubnet" {
  name                 = "agwsubnet"
  resource_group_name  = azurerm_resource_group.rg-inventory-dev.name
  virtual_network_name = azurerm_virtual_network.vnet-inventory-dev.name
  address_prefixes     = ["10.0.0.128/26"]
}


############################### PIP

# resource "azurerm_public_ip" "vm_pip" {
#   name                = "vm_pip"
#   resource_group_name = azurerm_resource_group.rg-inventory-dev.name
#   location            = var.location
#   allocation_method   = "Static"
#   tags                = local.common_tags
# }

resource "azurerm_network_interface" "vm_nic" {
  for_each            = local.vm_instances
  name                = each.key
  location            = var.location
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name

  ip_configuration {
    name                          = "testconfiguration1"
    subnet_id                     = azurerm_subnet.snet-iis.id
    private_ip_address_allocation = "Dynamic"
    # public_ip_address_id          = azurerm_public_ip.vm_pip.id
  }
}

########################################################### NSG
resource "azurerm_network_security_group" "nsg-inventory-dev-iis" {
  name                = "nsg-inventory-dev-iis"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  tags = {
    environment = "Production"
  }
}

################################################################# Association
resource "azurerm_subnet_network_security_group_association" "web" {
  subnet_id = azurerm_subnet.snet-iis.id
  #  network_interface_id      = azurerm_network_interface.web_nic.id  # This is hpw to attach nsg to nic
  network_security_group_id = azurerm_network_security_group.nsg-inventory-dev-iis.id
}

###########################################################NSG Rules rdp

resource "azurerm_network_security_rule" "nsg_iis" {
  name                        = "AllowRDP"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "3389"
  source_address_prefix       = "100.1.108.110/32"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.rg-inventory-dev.name
  network_security_group_name = azurerm_network_security_group.nsg-inventory-dev-iis.name

}



###########################################################NSG Rules http
resource "azurerm_network_security_rule" "nsg_allowHttp" {
  name                        = "AllowHttp"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "80"
  source_address_prefix       = "100.1.108.110"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.rg-inventory-dev.name
  network_security_group_name = azurerm_network_security_group.nsg-inventory-dev-iis.name

}

resource "azurerm_virtual_network_peering" "inventory_to_hub" {
  name                 = "peer-inventory-to-hub"
  resource_group_name  = azurerm_resource_group.rg-inventory-dev.name
  virtual_network_name = azurerm_virtual_network.vnet-inventory-dev.name
  remote_virtual_network_id = azurerm_virtual_network.hub_vnet.id
}


###########################################################NSG Rules https
# resource "azurerm_network_security_rule" "nsg_allow-Https" {
#   name                        = "AllowHttps"
#   priority                    = 120
#   direction                   = "Inbound"
#   access                      = "Allow"
#   protocol                    = "Tcp"
#   source_port_range           = "*"
#   destination_port_range      = "443"
#   source_address_prefix       = "100.1.108.110/32"
#   destination_address_prefix  = "*"
#   resource_group_name         = azurerm_resource_group.rg-inventory-dev.name
#   network_security_group_name = azurerm_network_security_group.nsg-inventory-dev-iis.name

# }


