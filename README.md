# Azure Squid Proxy Platform

A highly available, autoscaled, explicitly configured outbound Squid Proxy farm on Azure, using Terraform and GitHub Actions.

## Overview

This repository provides a complete, production-ready solution for managing outbound internet egress for internal Virtual Machines and Web Apps using an explicit proxy (Squid). It leverages Azure Virtual Machine Scale Sets (VMSS) behind an Internal Standard Load Balancer, exposed via Azure Private Link Service.

**Key Features:**
- **Autoscaling:** Initially based on CPU thresholds using a VMSS.
- **High Availability:** Minimum 2 instances always running, across Availability Zones (inherited from region setting), using Azure Load Balancer health probes for traffic distribution.
- **Private Exposure Only:** No public IP. Exposed via Azure Private Link Service to consumer VNets.
- **Rolling Upgrades:** Image-based rolling upgrades to ensure zero-downtime configuration/OS updates.
- **OIDC GitHub Actions:** No long-lived service principal secrets. Uses secure OIDC federation.
- **Fragment-Based Configuration:** Maintain Squid ACLs modularly using fragments located in `squid/acl/`.

## Prerequisites

1. An Azure Subscription and Tenant.
2. A GitHub organization or personal account that supports GitHub Actions environments.
3. Pre-configured Azure AD App Registration configured for GitHub OIDC Federation.
4. An existing Azure Storage Account configured for Terraform remote state.

### GitHub OIDC Setup
Create a Federated Credential for your App Registration pointing to this repository:
```json
{
  "issuer": "https://token.actions.githubusercontent.com",
  "subject": "repo:YourOrg/cloud-proxy-squid-azure:environment:dev",
  "audiences": ["api://AzureADTokenExchange"]
}
```

### Remote State Search & Bootstrap
To deploy the remote state Storage Account, run the provided bootstrap code once locally:
```bash
cd infra/global
terraform init
terraform apply
```

Then create Repository Variables in GitHub Actions:
- `TFSTATE_RG`: The resource group name created above (e.g. `rg-tfstate-global`).
- `TFSTATE_SA`: The storage account name created above.
- `TFSTATE_CONTAINER`: Usually `tfstate-squid`.

## Configuration Workflow

1. Edit the fragments in `squid/acl/` to change proxy rules (e.g., adding a package repository base URL).
2. Commit and raise a Pull Request.
3. The **PR Validation** action will render the full config and validate its syntax using a container.
4. Once merged, the **Image Build** pipeline will bake a new Azure Linux image with the new configuration.
5. The **Deploy** pipeline will kick off, deploying `dev`, then `test`, then `prod`, applying the Rolling Upgrade to the VM scale set.

## Rollback Flow

If a deployment introduces issues, you have two rollback options depending on the scope:
1. **Config Only Revert:** Revert the merged pull request in GitHub, which triggers a fast rebuild and automated redeployment.
2. **Infrastructure/Image Rollback:** Re-run a previous successful GitHub Action Deployment using the previously working image ID and run `terraform apply`.
