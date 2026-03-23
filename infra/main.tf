locals {
  env       = terraform.workspace
  name      = "squid-proxy-${local.env}"
  base_tags = merge(var.tags, { Environment = local.env, ManagedBy = "Terraform" })
}

module "resource_group" {
  source   = "./modules/resource-group"
  name     = "${local.name}-rg"
  location = var.location
  tags     = local.base_tags
}

module "network" {
  source                = "./modules/network"
  resource_group_name   = module.resource_group.name
  location              = var.location
  vnet_name             = "${local.name}-vnet"
  address_space         = var.address_space
  proxy_subnet_name     = "snet-proxy"
  proxy_subnet_prefixes = var.proxy_subnet_prefixes
  pls_subnet_name       = "snet-pls"
  pls_subnet_prefixes   = var.pls_subnet_prefixes
  enable_public_ip      = var.enable_public_ip
  tags                  = local.base_tags
}

module "log_analytics" {
  source              = "./modules/log-analytics"
  name                = "${local.name}-law"
  resource_group_name = module.resource_group.name
  location            = var.location
  retention_in_days   = 30
  tags                = local.base_tags
}

# Image gallery could be global, but for complete standalone environments we provision one per env.
# In a real enterprise this might be shared, but the pattern allows overrides.
module "image_gallery" {
  source              = "./modules/image-gallery"
  name                = replace("${local.name}gal", "-", "")
  resource_group_name = module.resource_group.name
  location            = var.location
  tags                = local.base_tags
}

module "image_builder" {
  source              = "./modules/image-builder"
  name                = "${local.name}-aib"
  resource_group_name = module.resource_group.name
  location            = var.location
  gallery_id          = module.image_gallery.gallery_id
  gallery_name        = module.image_gallery.gallery_name
  image_name          = "azure-linux-squid"
  tags                = local.base_tags
}

module "load_balancer" {
  source              = "./modules/load-balancer"
  name                = "${local.name}-lb"
  resource_group_name = module.resource_group.name
  location            = var.location
  subnet_id           = module.network.proxy_subnet_id
  private_ip_address  = null
  enable_public_ip    = var.enable_public_ip
  tags                = local.base_tags
}

module "vmss" {
  source              = "./modules/vmss-squid"
  name                = "${local.name}-vmss"
  resource_group_name = module.resource_group.name
  location            = var.location
  subnet_id           = module.network.proxy_subnet_id
  backend_pool_id     = module.load_balancer.backend_pool_id
  
  # Wait for the packer image before applying infrastructure fully if needed, or provide generic if not yet built.
  # For chicken/egg, typically a default empty image var is allowed, but we require an image ID.
  image_id            = var.squid_image_id
  
  instance_count      = var.min_instances
  min_instances       = var.min_instances
  max_instances       = var.max_instances
  vm_size             = var.vm_size
  admin_username      = var.admin_username
  ssh_public_key      = var.ssh_public_key
  
  enable_public_ip    = var.enable_public_ip
  dcr_id              = module.log_analytics.dcr_id
  la_workspace_id     = module.log_analytics.workspace_id
  tags                = local.base_tags
}

module "private_link_service" {
  source                                      = "./modules/private-link-service"
  name                                        = "${local.name}-pls"
  resource_group_name                         = module.resource_group.name
  location                                    = var.location
  load_balancer_frontend_ip_configuration_id  = module.load_balancer.frontend_ip_configuration_id
  nat_ip_configuration_subnet_id              = module.network.pls_subnet_id
  tags                                        = local.base_tags
}

module "monitoring" {
  source              = "./modules/monitoring"
  resource_group_name = module.resource_group.name
  location            = var.location
  workspace_id        = module.log_analytics.workspace_id
  vmss_id             = module.vmss.vmss_id
  action_group_email  = var.admin_email
  tags                = local.base_tags
}

# Role Assignment: VMSS identity needs 'Publisher' rights on its own DCR to push logs
resource "azurerm_role_assignment" "ama_publisher" {
  scope                = module.log_analytics.dcr_id
  role_definition_name = "Monitoring Metrics Publisher"
  principal_id         = module.vmss.principal_id
}
