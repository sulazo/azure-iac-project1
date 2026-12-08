
###########################################################AGW PIP
resource "azurerm_public_ip" "agw_ip" {
  name                = "pip-inventory-dev-appgw"
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = "shola-inventory-dev"
}

#################################################APP GatWay 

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
  frontend_port {
    name = "port-443-front-end"
    port = 443
  }
  # Load the lab certificate for the HTTPS listener.
  ssl_certificate {
    name     = "inventory-lab-cert"
    data     = filebase64("${path.module}/certs/inventory.pfx")
    password = var.appgw_pfx_password
  }

  frontend_ip_configuration {
    name                 = "public-frontend"
    public_ip_address_id = azurerm_public_ip.agw_ip.id
  }
  #####################################Backend setting s
  backend_address_pool {

    name         = "iis-pool"
    ip_addresses = [for vm in azurerm_windows_virtual_machine.vm_iis : vm.private_ip_address]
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
  #####################routing Rule for port 80 
  http_listener {
    name                           = "inventory-http-listener"
    frontend_ip_configuration_name = "public-frontend"
    frontend_port_name             = "port-80-frontend"
    protocol                       = "Http"
  }

  http_listener {
    name                           = "inventory-https-listener"
    frontend_ip_configuration_name = "public-frontend"
    frontend_port_name             = "port-443-front-end"
    protocol                       = "Https"
    ssl_certificate_name           = "inventory-lab-cert"
  }

  # Forward HTTP requests to IIS.
  request_routing_rule {
    name                       = "inventory-http-route"
    priority                   = 9
    rule_type                  = "Basic"
    http_listener_name         = "inventory-http-listener"
    backend_address_pool_name  = "iis-pool"
    backend_http_settings_name = "iis-http-setting"
  }

  request_routing_rule {
    http_listener_name         = "inventory-https-listener"
    name                       = "inventory-https-route"
    backend_address_pool_name  = "iis-pool"
    backend_http_settings_name = "iis-http-setting"
    priority                   = 10
    rule_type                  = "Basic"

  }




}
# Terminate TLS at the gateway, then forward to the same IIS backend.

output "app_gw_pip" {
  value = azurerm_public_ip.agw_ip.ip_address

}
# Gateway public IP
# Gateway subnet and SKU
# Frontend IP and port
# IIS backend pool and HTTP settings
# Inventory health probe
# HTTP listener and routing rule