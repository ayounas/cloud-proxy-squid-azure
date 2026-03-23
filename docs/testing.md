# Testing Strategy

Our approach relies heavily on shifting-left tests and automating validation. There are three tiers:

1. **Static and Component Tests (PR time)**: 
   - We run a Python unit test suite against `render.py` to ensure our templating script safely and deterministically constructs `.conf` blocks.
   - We render the squid configuration on the ubuntu-latest runner and parse it with `squid -k parse` within a container. This ensures the compiled rules are logically valid squid semantics.

2. **Integration and Smoke Testing (Deploy time)**:
   - After Terraform builds or mutates the environment, `verify-deployment.sh` runs. This script performs CLI bounds checking to explicitly ensure the VMSS obeys HA (2 instances minimum).
   - It checks the Azure Resource Manager boolean values representing real VM health extension states showing instance health.
   - It verifies the Private Link Service endpoints mapped properly.

3. **End-to-End Environment Test (Developer Sandbox)**:
   - Within a `dev` workspace, one can deploy a dummy VM with an attached Private Endpoint linking to the Private Link Service alias to confirm traffic flows physically. A standard cURL requesting port 443 proxy pass validates both ILB and Squid logic.
