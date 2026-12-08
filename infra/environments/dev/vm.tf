


resource "azurerm_windows_virtual_machine" "vm_iis" {
  for_each            = local.vm_instances
  name                = each.value
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  location            = var.location
  size                = "Standard_B2s"
  admin_username      = "adminuser"
  admin_password      = var.password


  network_interface_ids = [
    azurerm_network_interface.vm_nic[each.key].id,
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
  # Enables the system-assigned managed identity
  identity {
    type = "SystemAssigned"
  }
}



resource "azurerm_virtual_machine_extension" "iis_script" {
  for_each = azurerm_windows_virtual_machine.vm_iis
  name     = "install-iis"
  # virtual_machine_id   = azurerm_windows_virtual_machine.vm_iis[each.key].id
  virtual_machine_id = each.value.id

  publisher            = "Microsoft.Compute"
  type                 = "CustomScriptExtension"
  type_handler_version = "1.10"

  settings = jsonencode(
    {
      commandToExecute = "powershell.exe -NoProfile -EncodedCommand ${textencodebase64(
        file("${path.module}/customscript.ps1"),
        "UTF-16LE"
      )}"
    }
  )
}


resource "azurerm_virtual_machine_run_command" "deploy_inventory" {
  for_each           = local.vm_instances
  name               = "deploy-inventory"
  location           = var.location
  virtual_machine_id = azurerm_windows_virtual_machine.vm_iis[each.key].id

  source {
    script = file("${path.module}/Deploy-Inventory.ps1")
  }

  depends_on = [azurerm_virtual_machine_extension.iis_script]
}
#  RSV 
#  data "azurerm_"
resource "azurerm_recovery_services_vault" "iis_rsv" {
  name                = "iisrsv"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  sku                 = "Standard"
}


# Azure backup plolicy 
resource "azurerm_backup_policy_vm" "iis_daily" {
  name                = "iisvaultpolicy"
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  recovery_vault_name = azurerm_recovery_services_vault.iis_rsv.name

  policy_type                    = "V2"
  timezone                       = "UTC"
  instant_restore_retention_days = 10

  backup {
    frequency = "Daily"
    time      = "23:00"
  }
  retention_daily {
    count = 10
  }
}

resource "azurerm_backup_protected_vm" "iis_backup_policy_attached" {
  for_each            = azurerm_windows_virtual_machine.vm_iis
  resource_group_name = azurerm_resource_group.rg-inventory-dev.name
  recovery_vault_name = azurerm_recovery_services_vault.iis_rsv.name
  source_vm_id        = each.value.id
  backup_policy_id    = azurerm_backup_policy_vm.iis_daily.id
}