locals {
  common_tags = {
    Workload    = "inventory"
    Environment = "dev"
    ManagedBy   = "terraform"
    Project     = "platform-engineer-bootcamp"

  }
  vm_instances = {
    vm1 = "vm-inv-dev-01"
    vm2 = "vm-inv-dev-02"
  }
}