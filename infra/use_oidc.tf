variable "use_oidc" {
  type        = bool
  description = "Use OIDC auth for AzureRM provider. Set to false for manual CLI deployments."
  default     = false
}
