#!/usr/bin/env bash
set -e

echo "Updating system packages..."
sudo tdnf update -y

echo "Installing Squid and dependencies..."
sudo tdnf install -y squid python3

echo "Configuring Squid log directory for AMA..."
sudo mkdir -p /var/log/squid
sudo chown -R squid:squid /var/log/squid
sudo chmod 755 /var/log/squid

echo "Enabling Squid service..."
sudo systemctl enable squid

# Create a simple health check script that the load balancer can probe
cat << 'EOF' | sudo tee /usr/local/bin/proxy-health-check.sh
#!/usr/bin/env bash
# Simple check logic: proxy is healthy if squid is listening on 3128
if ss -tuln | grep -q ":3128"; then
    echo -e "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nOK"
else
    echo -e "HTTP/1.1 503 Service Unavailable\r\nContent-Length: 0\r\n\r\n"
fi
EOF

sudo chmod +x /usr/local/bin/proxy-health-check.sh

# Run health check responder as a simple systemd service using socat or python
sudo tdnf install -y socat

cat << 'EOF' | sudo tee /etc/systemd/system/proxy-healthcheck.service
[Unit]
Description=Squid Proxy Health Check Responder
After=network.target squid.service

[Service]
ExecStart=/usr/bin/socat TCP-LISTEN:8080,fork,reuseaddr EXEC:/usr/local/bin/proxy-health-check.sh
Restart=always
User=nobody
Group=nobody

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable proxy-healthcheck.service

echo "Squid installation completed."
