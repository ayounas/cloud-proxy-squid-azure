#!/usr/bin/env bash
set -e

echo "Applying baseline hardening to Azure Linux OS..."
# For CBL-Mariner / Azure Linux, the security defaults are already tight.
# Example basic hardening:
sudo sed -i 's/^#PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
sudo systemctl restart sshd

# Clear bash history
cat /dev/null > ~/.bash_history && history -c

echo "OS Hardening completed."
