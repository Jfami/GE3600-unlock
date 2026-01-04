#!/bin/bash
# OpenVPN Client Config Patcher - Disable DCO for Stability
# GL-BE3600 Firmware 4.8.1 (CN)
# 
# This script patches OpenVPN client configs to disable DCO (Data Channel Offload)
# which causes kernel crashes and connection instability on GL-BE3600

set -e

ROUTER_IP="${1:-192.168.8.1}"
ROUTER_PASS="${2}"
ROUTER_USER="root"
PROFILE_PATH="/etc/openvpn/profiles"

echo "======================================"
echo "OpenVPN Config Patcher - Disable DCO"
echo "======================================"
echo ""

if [ -z "$ROUTER_PASS" ]; then
    echo "Enter router password:"
    read -s ROUTER_PASS
    echo ""
fi

echo "[1/3] Finding OpenVPN profiles..."
PROFILES=$(sshpass -p "$ROUTER_PASS" ssh -o StrictHostKeyChecking=no $ROUTER_USER@$ROUTER_IP "find $PROFILE_PATH -name '*.ovpn' 2>/dev/null")

if [ -z "$PROFILES" ]; then
    echo "No OpenVPN profiles found"
    exit 0
fi

echo "Found profiles:"
echo "$PROFILES"
echo ""

echo "[2/3] Patching profiles to disable DCO..."
for profile in $PROFILES; do
    echo "Patching: $profile"
    sshpass -p "$ROUTER_PASS" ssh -o StrictHostKeyChecking=no $ROUTER_USER@$ROUTER_IP "
        # Add disable-dco if not present
        grep -q 'disable-dco' $profile || sed -i '/^verb 3/a disable-dco' $profile
        
        # Add stability options if not present
        grep -q 'ping 10' $profile || sed -i '/^verb 3/a ping 10' $profile
        grep -q 'ping-restart 60' $profile || sed -i '/^verb 3/a ping-restart 60' $profile
        grep -q 'persist-key' $profile || sed -i '/^verb 3/a persist-key' $profile
        grep -q 'persist-tun' $profile || sed -i '/^verb 3/a persist-tun' $profile
        
        echo '✓ Patched: $profile'
    "
done

echo ""
echo "[3/3] Restarting OpenVPN..."
sshpass -p "$ROUTER_PASS" ssh -o StrictHostKeyChecking=no $ROUTER_USER@$ROUTER_IP "/etc/init.d/openvpn restart"

echo ""
echo "======================================"
echo "✓ All OpenVPN profiles patched!"
echo "======================================"
echo ""
echo "Changes applied:"
echo "- disable-dco: Prevents kernel crashes"
echo "- ping 10: Keepalive every 10 seconds"
echo "- ping-restart 60: Reconnect after 60s timeout"
echo "- persist-key/persist-tun: Maintain connection state"
echo ""
