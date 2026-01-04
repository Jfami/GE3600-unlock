#!/bin/bash
# GL-BE3600 Region Unlock Deployment Script
# Firmware: 4.8.1 (CN)
# Usage: ./deploy.sh [router_ip] [password]

set -e

# Configuration
ROUTER_IP="${1:-192.168.8.1}"
ROUTER_PASS="${2}"
ROUTER_USER="root"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "======================================"
echo "GL-BE3600 Region Unlock Deployment"
echo "Firmware: 4.8.1 (CN)"
echo "======================================"
echo ""

# Check if password is provided
if [ -z "$ROUTER_PASS" ]; then
    echo -e "${YELLOW}Enter router password:${NC}"
    read -s ROUTER_PASS
    echo ""
fi

# Check if sshpass is installed
if ! command -v sshpass &> /dev/null; then
    echo -e "${RED}Error: sshpass is not installed${NC}"
    echo "Install it with: brew install sshpass (macOS) or apt-get install sshpass (Linux)"
    exit 1
fi

echo -e "${GREEN}[1/6] Connecting to router...${NC}"
sshpass -p "$ROUTER_PASS" ssh -o StrictHostKeyChecking=no $ROUTER_USER@$ROUTER_IP "echo 'Connected successfully'" || {
    echo -e "${RED}Failed to connect to router${NC}"
    exit 1
}

echo -e "${GREEN}[2/6] Deploying rc.local (persistent unlock script)...${NC}"
sshpass -p "$ROUTER_PASS" ssh -o StrictHostKeyChecking=no $ROUTER_USER@$ROUTER_IP "cat > /etc/rc.local" < scripts/rc.local
sshpass -p "$ROUTER_PASS" ssh -o StrictHostKeyChecking=no $ROUTER_USER@$ROUTER_IP "chmod +x /etc/rc.local"

echo -e "${GREEN}[3/6] Executing unlock script...${NC}"
sshpass -p "$ROUTER_PASS" ssh -o StrictHostKeyChecking=no $ROUTER_USER@$ROUTER_IP "/etc/rc.local"

echo -e "${GREEN}[4/6] Restarting web UI services...${NC}"
sshpass -p "$ROUTER_PASS" ssh -o StrictHostKeyChecking=no $ROUTER_USER@$ROUTER_IP "/etc/init.d/uhttpd restart && /etc/init.d/rpcd restart"

echo -e "${GREEN}[5/6] Verifying unlock...${NC}"
WIFI_REGION=$(sshpass -p "$ROUTER_PASS" ssh -o StrictHostKeyChecking=no $ROUTER_USER@$ROUTER_IP "uci show wireless.wifi0.country" | cut -d"'" -f2)
REGION_LOCK=$(sshpass -p "$ROUTER_PASS" ssh -o StrictHostKeyChecking=no $ROUTER_USER@$ROUTER_IP "uci show glconfig.general.region_lock" | cut -d"'" -f2)
MODEL=$(sshpass -p "$ROUTER_PASS" ssh -o StrictHostKeyChecking=no $ROUTER_USER@$ROUTER_IP "cat /tmp/sysinfo/model")

echo ""
echo "======================================"
echo "Verification Results:"
echo "======================================"
echo "WiFi Region: $WIFI_REGION"
echo "Region Lock: $REGION_LOCK"
echo "Model: $MODEL"
echo ""

if [ "$WIFI_REGION" = "US" ] && [ "$REGION_LOCK" = "0" ]; then
    echo -e "${GREEN}✓ Unlock successful!${NC}"
    echo ""
    echo "Next steps:"
    echo "1. Open http://$ROUTER_IP in your browser"
    echo "2. Clear browser cache (Cmd+Shift+R or Ctrl+Shift+R)"
    echo "3. VPN options should now be visible in the admin panel"
    echo ""
else
    echo -e "${RED}✗ Unlock verification failed${NC}"
    echo "Please check the logs and try again"
    exit 1
fi

echo -e "${GREEN}[6/6] Deployment complete!${NC}"
echo ""
echo "======================================"
echo "Important Notes:"
echo "======================================"
echo "- All changes persist across reboots"
echo "- If you factory reset, re-run this script"
echo "- Avoid updating to CN firmware"
echo "- For VPN stability, disable-dco is auto-applied"
echo ""
