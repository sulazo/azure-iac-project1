
resource "azurerm_windows_virtual_machine" "vm_indev01" {
  name                = "vm-inv-dev-01"
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  location            = var.location
  size                = "Standard_B2s"
  admin_username      = "adminuser"
  admin_password      = var.password
  network_interface_ids = [
    azurerm_network_interface.vm_nic.id,
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2016-Datacenter"
    version   = "latest"
  }
}



resource "azurerm_virtual_machine_extension" "iis_script" {
  name                 = "install-iis"
  virtual_machine_id   = azurerm_windows_virtual_machine.vm_indev01.id
  publisher            = "Microsoft.Compute"
  type                 = "CustomScriptExtension"
  type_handler_version = "1.10"

  settings = jsonencode(
    {
      commandToExecute = "powershell.exe -NoProfile -EncodedCommand ${textencodebase64(
        file("${path.module}/../customscript.ps1"),
        "UTF-16LE"
      )}"
    }
  )
}


resource "azurerm_virtual_machine_run_command" "deploy_inventory" {
  name               = "deploy-inventory"
  location           = var.location
  virtual_machine_id = azurerm_windows_virtual_machine.vm_indev01.id

  source {
    script = file("${path.module}/Deploy-Inventory.ps1")
  }

  depends_on = [azurerm_virtual_machine_extension.iis_script]
}