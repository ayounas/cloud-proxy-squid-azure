# Architecture

## Conceptual Design
The platform architecture implements an explicitly declared outbound proxy to satisfy corporate outbound traffic controls. The overarching philosophy is "cattle, not pets". Individual instances are ephemeral and are replaced entirely during config updates or OS patching.

## Scaling Model
We chose **Azure Virtual Machine Scale Sets** with an internal Load Balancer. While a containerized approach (e.g., AKS or ACI) might be popular, proxy workloads are often tightly coupled to OS networking stack performance. Azure Linux (CBL-Mariner) provides a deeply optimized guest agent for Azure. The VMSS scales dynamically between 2 and 10 nodes based purely on Percentage CPU, ensuring we don't overspend during idle hours.

## Network Flow
1. **Client Request:** Internal VM/App reaches out via an Azure Private Endpoint in its own Consumer VNet.
2. **Private Link Service:** The consumer PE maps to the Provider Private Link Service, which is attached to the proxy farm's Frontend IP of the Internal Standard Load Balancer.
3. **Load Balancing:** Traffic hits the ILB, which forwards it to an active VMSS node evaluated as healthy by the Health Probe on port `8080`.
4. **Proxy:** Squid (`3128`) evaluates the request against its ACLs.
5. **Egress:** If permitted, the request exits via Azure NAT Gateway or default outbound path (depending on your environment's default route) towards the Internet.

## Patching Model
Patching is strictly image-based. A PR triggers a Packer build that provisions an Azure Linux image with `tdnf update -y`, thus pulling the latest security updates and our freshest `squid.conf`. Terraform then modifies the target `source_image_id` on the VMSS, triggering Azure's Rolling Upgrade policy to swap the instances while pausing between batches.

## Logging Model
Logs heavily rely on Azure Monitor Agent. Rather than parsing raw syslogs, Squid outputs direct JSON logs (`azure_json` format). An Azure Data Collection Rule picks these up as custom text logs (`Custom-SquidAccess_CL`) and drops them into a central Log Analytics workspace where they can be queried using KQL.
