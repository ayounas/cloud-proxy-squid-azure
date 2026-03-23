output "resource_group_name" {
  value       = module.resource_group.name
  description = "Name of the main resource group"
}

output "vnet_name" {
  value       = module.network.vnet_name
  description = "Name of the virtual network"
}

output "private_link_service_alias" {
  value       = module.private_link_service.alias
  description = "Alias for the Private Link Service, used by consumers to attach Private Endpoints"
}

output "private_link_service_id" {
  value       = module.private_link_service.id
  description = "ID of the Private Link Service"
}

output "image_gallery_name" {
  value       = module.image_gallery.gallery_name
  description = "Name of the shared image gallery for this environment"
}

output "squid_image_definition_id" {
  value       = module.image_gallery.image_id
  description = "ID of the image definition to be built by Packer"
}
