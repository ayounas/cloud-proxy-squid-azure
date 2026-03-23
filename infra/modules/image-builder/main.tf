variable "name" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "gallery_id" { type = string }
variable "gallery_name" { type = string }
variable "image_name" { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}

data "azurerm_client_config" "current" {}

resource "azurerm_user_assigned_identity" "aib_identity" {
  name                = "${var.name}-id"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_role_assignment" "aib_gallery_contributor" {
  scope                = var.gallery_id
  role_definition_name = "Contributor"
  principal_id         = azurerm_user_assigned_identity.aib_identity.principal_id
}

resource "azurerm_role_assignment" "aib_rg_contributor" {
  scope                = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${var.resource_group_name}"
  role_definition_name = "Contributor"
  principal_id         = azurerm_user_assigned_identity.aib_identity.principal_id
}

resource "azurerm_storage_account" "aib_staging" {
  name                     = replace("${var.name}stg", "-", "")
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
}

resource "azurerm_storage_container" "aib_payloads" {
  name                  = "payloads"
  storage_account_name  = azurerm_storage_account.aib_staging.name
  container_access_type = "private"
}

resource "azurerm_role_assignment" "aib_storage_reader" {
  scope                = azurerm_storage_account.aib_staging.id
  role_definition_name = "Storage Blob Data Reader"
  principal_id         = azurerm_user_assigned_identity.aib_identity.principal_id
}

# In azurerm v4, azurerm_image_template has been removed.
# We must use azapi_resource instead for Azure Image Builder.
resource "azapi_resource" "image_template" {
  type      = "Microsoft.VirtualMachineImages/imageTemplates@2023-07-01"
  name      = var.name
  parent_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${var.resource_group_name}"
  location  = var.location
  tags      = var.tags
  
  body = {
    properties = {
      buildTimeoutInMinutes = 60
      source = {
        type      = "PlatformImage"
        publisher = "MicrosoftCBLMariner"
        offer     = "cbl-mariner"
        sku       = "cbl-mariner-2-gen2"
        version   = "latest"
      }
      vmProfile = {
        vmSize = "Standard_DC2s_v3"
      }
      customize = [
        {
          type = "Shell"
          name = "DownloadPayload"
          inline = [
            "echo 'Downloading installation payload...'",
            "sudo tdnf install -y curl tar ca-certificates jq",
            "TOKEN=$(curl -s 'http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https%3A%2F%2Fstorage.azure.com%2F' -H Metadata:true | jq -r '.access_token')",
            "curl -sL -H \"x-ms-version: 2017-11-09\" -H \"Authorization: Bearer $TOKEN\" https://${azurerm_storage_account.aib_staging.name}.blob.core.windows.net/payloads/payload.tar.gz -o /tmp/payload.tar.gz",
            "cd /tmp && tar -xzf payload.tar.gz",
            "chmod +x /tmp/payload/image/scripts/*.sh",
            "echo 'Running Squid Installation Script...'",
            "sudo bash /tmp/payload/image/scripts/install-squid.sh",
            "echo 'Applying configs...'",
            "sudo mkdir -p /etc/squid/config",
            "sudo cp -r /tmp/payload/squid/* /etc/squid/config/",
            "sudo cp /tmp/payload/tools/render-squid-config/render.py /usr/local/bin/render-squid.py",
            "sudo chmod +x /usr/local/bin/render-squid.py",
            "sudo /usr/local/bin/render-squid.py --template /etc/squid/config/templates/squid.conf.template --ports-dir /etc/squid/config/acl/ports --dest-dir /etc/squid/config/acl/destinations --allow-dir /etc/squid/config/acl/allow --deny-dir /etc/squid/config/acl/deny --output /etc/squid/squid.conf",
            "sudo chown root:squid /etc/squid/squid.conf",
            "echo 'Running OS Hardening...'",
            "sudo bash /tmp/payload/image/scripts/harden-os.sh"
          ]
        }
      ]
      validate = {
        continueDistributeOnFailure = false
        sourceValidationOnly        = false
        inVMValidations = [
          {
            type = "Shell"
            name = "ValidateSquidActive"
            inline = [
              "echo 'Starting Native AIB Validation...'",
              "systemctl is-active --quiet squid || (echo 'Squid is not active!'; exit 1)",
              "echo 'Squid is active. Validating TCP listener...'",
              "ss -tuln | grep -q ':3128' || (echo 'Squid is not listening on 3128!'; exit 1)",
              "echo 'Validation Successful.'"
            ]
          }
        ]
      }
      distribute = [
        {
          type           = "SharedImage"
          runOutputName  = "SharedImageGallery"
          galleryImageId = "${var.gallery_id}/images/${var.image_name}"
          replicationRegions = [
            var.location
          ]
          artifactTags = var.tags
        }
      ]
    }
    identity = {
      type = "UserAssigned"
      userAssignedIdentities = {
        (azurerm_user_assigned_identity.aib_identity.id) = {}
      }
    }
  }
}

output "template_id" {
  value = azapi_resource.image_template.id
}
output "template_name" {
  value = azapi_resource.image_template.name
}
output "staging_storage_account_name" {
  value = azurerm_storage_account.aib_staging.name
}
output "staging_container_name" {
  value = azurerm_storage_container.aib_payloads.name
}
