# Day 2 Operations

## Rule Changes Workflow

Rule changes are driven entirely through Git.
Operators do NOT SSH into the VM instances to change active configurations.
Instead:
1. Open a new branch.
2. Edit the `.txt` or `.conf` file inside `squid/acl/...`. E.g., adding `www.example.com` to `destinations/internal_tools.txt`.
3. Raise a Pull Request against `main`.
4. Wait for the automated PR validation (Docker container parses the compiled config).
5. Merge into `main` after approval.
6. The CI/CD pipeline runs `packer build` to spin a new image version, then `terraform apply` triggers Azure VMSS rolling updates.

## Image and OS Updates

Squid versions and host OS packages are updated transparently whenever a Packer build runs. A GitHub Action schedule could be created (e.g. `cron: '0 0 * * 0'`) to build a fresh image weekly, keeping the OS inherently patched. Since it's Azure Linux, critical patches are also usually pulled upstream very quickly. We rely on the Rolling Upgrade capability to replace instances seamlessly.

## Troubleshooting Instances

You should not need to SSH into instances, as all logs (access and system) are shipped centrally to the configured Log Analytics Workspace using the Azure Monitor Agent. However, if SSH is strictly necessary for deep debugging during development, you may need to deploy Azure Bastion, as there are no public IPs. Use the generic `azureuser` and the private SSH key injected during deployment.
