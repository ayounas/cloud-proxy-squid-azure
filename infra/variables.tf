variable "location" {
  type        = string
  description = "Azure region for deployment"
}

variable "address_space" {
  type        = list(string)
  description = "VNet address space"
}

variable "proxy_subnet_prefixes" {
  type        = list(string)
  description = "Subnet prefixes for the Proxy instances"
}

variable "pls_subnet_prefixes" {
  type        = list(string)
  description = "Subnet prefixes for the Private Link Service NAT IPs"
}

variable "squid_image_id" {
  type        = string
  description = "The specific Azure Compute Gallery image ID to deploy for the VMSS"
}

variable "min_instances" {
  type        = number
  description = "Minimum Number of proxy instances"
  default     = 2
}

variable "max_instances" {
  type        = number
  description = "Maximum number of proxy instances"
  default     = 10
}

variable "vm_size" {
  type        = string
  description = "Size of the VMSS instances"
  default     = "Standard_D2s_v5"
}

variable "admin_username" {
  type        = string
  description = "Linux admin username"
  default     = "azureuser"
}

variable "ssh_public_key" {
  type        = string
  description = "SSH public key for the admin user"
}

variable "admin_email" {
  type        = string
  description = "Email address for alerts"
}

variable "tags" {
  type        = map(string)
  description = "Additional tags applied to resources"
  default     = {}
}

variable "enable_public_ip" {
  type        = bool
  description = "If true, exposes load balancer and VMSS instances to the internet via Public IPs. ONLY for sandbox/dev testing constraints"
  default     = false
}
