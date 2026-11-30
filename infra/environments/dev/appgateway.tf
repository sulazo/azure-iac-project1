
###########################################################AGW PIP
resource "azurerm_public_ip" "agw_ip" {
  name                = "pip-inventory-dev-appgw"
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label = "shola-inventory-dev"
}

###########################################################APP Gate Way 

resource "azurerm_application_gateway" "agw" {
  name                = "agw-inventory-dev"
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  location            = var.location
  sku {
    name     = "Standard_v2"
    tier     = "Standard_v2"
    capacity = 1


  }

  gateway_ip_configuration {
    name      = "my-gateway-ip-configuration"
    subnet_id = azurerm_subnet.agwsubnet.id
  }
  #####################################Front end settings
  frontend_port {
    name = "port-80-frontend"
    port = 80
  }

  frontend_ip_configuration {
    name                 = "port-80-frontend-config"
    public_ip_address_id = azurerm_public_ip.agw_ip.id
  }
  #####################################back end setting s
  backend_address_pool {
    name         = "iis-pool"
    ip_addresses = [azurerm_windows_virtual_machine.vm_indev01.private_ip_address]
  }

  backend_http_settings {
    name                  = "iis-http-setting"
    cookie_based_affinity = "Disabled"
    probe_name            = "inventory-health-probe"
    port                  = 80
    protocol              = "Http"
    request_timeout       = 60
  }
  probe {
    name                = "inventory-health-probe"
    protocol            = "Http"
    timeout             = 10
    path                = "/inventory/health.txt"
    unhealthy_threshold = 3
    host                = "127.0.0.1"
    interval            = 30
    match {
      status_code = ["200"]
    }
  }
  #####################routing Rule
  http_listener {
    name                           = "inventory-http-listener"
    frontend_ip_configuration_name = "port-80-frontend-config"
    frontend_port_name             = "port-80-frontend"
    protocol                       = "Http"
  }

  request_routing_rule {
    name                       = "request_routing_rule_name"
    priority                   = 9
    rule_type                  = "Basic"
    http_listener_name         = "inventory-http-listener"
    backend_address_pool_name  = "iis-pool"
    backend_http_settings_name = "iis-http-setting"
  }
}

output "app_gw_pip" {
  value =azurerm_public_ip.agw_ip.ip_address
  
}
# Gateway public IP
# Gateway subnet and SKU
# Frontend IP and port
# IIS backend pool and HTTP settings
# Inventory health probe
# HTTP listener and routing rule