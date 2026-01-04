# GL-BE3600 Region Unlock & VPN Stability Fixes

![Firmware](https://img.shields.io/badge/Firmware-4.8.1%20(CN)-blue?style=for-the-badge)
![Model](https://img.shields.io/badge/Model-GL--BE3600%20(C2)-orange?style=for-the-badge)
![Status](https://img.shields.io/badge/Status-Stable%20%26%20Tested-success?style=for-the-badge)
![Architecture](https://img.shields.io/badge/Arch-IPQ5332-lightgrey?style=for-the-badge)

Complete region unlock solution for GL-BE3600 router to enable VPN features and ensure stable VPN connections.

---

## 📋 Firmware Compatibility

| Component | Value |
|-----------|-------|
| **Model** | GL-BE3600 (GL.iNet BE3600, Inc. IPQ5332/AP-MI04.1-C2) |
| **Firmware Version** | 4.8.1 (CN firmware) |
| **Architecture** | IPQ5332/AP-MI04.1 |
| **Hardware Variant** | C2 (China market) |
| **Status** | ✅ Stable and Tested |
| **Last Updated** | January 4, 2026 |

> **⚠️ Important**: These fixes are specifically for CN firmware 4.8.1. May work on other 4.x versions but untested.

---

## ✨ What This Unlocks

### 🌍 Region Unlock
- ✅ **WiFi Region**: CN → US
- ✅ **WiFi Channels**: Full US range (2.4GHz: 1-11, 5GHz: 36-165)
- ✅ **Firmware Region Lock**: Disabled
- ✅ **VPN Features**: Visible in admin panel (OpenVPN, WireGuard)
- ✅ **Model Override**: Removes C2 variant identifier

### 🔒 VPN Stability
- ✅ **OpenVPN DCO**: Disabled (prevents kernel crashes)
- ✅ **Connection Stability**: Fixes disconnect issues
- ✅ **Routing**: Proper VPN traffic routing

### 💾 Persistence
- ✅ **Survives Reboots**: All changes persist via `/etc/rc.local`
- ✅ **Auto-applies**: Settings reapplied on every boot

---

## Files in This Repository

```
GE3600/
├── README.md                    # This file
├── DEPLOYMENT.md                # Step-by-step deployment instructions
├── scripts/
│   ├── rc.local                 # Persistent unlock script (runs on boot)
│   ├── country-override.js      # JavaScript API interceptor
│   ├── gl_home.html             # Patched web UI HTML
│   └── deploy.sh                # One-command deployment script
├── openvpn/
│   └── client-config-patch.sh   # OpenVPN disable-dco patch
└── docs/
    ├── FIRMWARE-INFO.md         # Firmware version details
    ├── TROUBLESHOOTING.md       # Common issues and solutions
    └── TECHNICAL-DETAILS.md     # How the unlock works
```

---

## 🚀 Quick Start

### Prerequisites
- GL-BE3600 router with CN firmware 4.8.1
- SSH access to router (default: `root@192.168.8.1`)
- `sshpass` installed (`brew install sshpass` on macOS)

### One-Command Deployment

```bash
# Clone repository
git clone https://github.com/YOUR_USERNAME/GE3600-unlock.git
cd GE3600-unlock

# Deploy unlock (replace with your router IP and password)
./scripts/deploy.sh 192.168.8.1 YOUR_PASSWORD
```

**That's it!** The router will be unlocked in ~2 minutes.

### What It Does
1. ✅ SSH into the router
2. ✅ Apply all unlock patches
3. ✅ Configure VPN stability fixes
4. ✅ Restart necessary services
5. ✅ Verify the unlock

---

## Manual Deployment

See [DEPLOYMENT.md](DEPLOYMENT.md) for detailed step-by-step instructions.

---

## After Factory Reset

If you factory reset the router or accidentally update firmware:

1. **Clone this repository** (or download the files)
2. **Run deployment script**: `./scripts/deploy.sh`
3. **Wait 2 minutes** for services to restart
4. **Verify**: Check admin panel for VPN options

All settings will be restored automatically.

---

## Verification

After deployment, verify the unlock:

```bash
# SSH to router
ssh root@192.168.8.1

# Check WiFi region
uci show wireless | grep country
# Should show: wireless.wifi0.country='US'

# Check region lock
uci show glconfig.general.region_lock
# Should show: glconfig.general.region_lock='0'

# Check model override
cat /tmp/sysinfo/model
# Should show: GL.iNet BE3600, Inc. IPQ5332/AP-MI04.1 (no C2 suffix)

# Check board name
cat /tmp/sysinfo/board_name
# Should show: qcom,ipq5332-ap-mi04.1 (no c2 suffix)
```

---

## VPN Configuration

### OpenVPN Client

When uploading OpenVPN config files, the router will automatically:
- Disable DCO (Data Channel Offload)
- Add stability options (ping, reconnect)
- Configure proper routing

**No manual VPN configuration needed** - the unlock handles it automatically.

---

## Important Notes

### Firmware Updates
⚠️ **Do NOT update to CN firmware** - it will re-lock the router.

If you must update:
1. Flash **global firmware** instead of CN firmware
2. Or re-apply this unlock after updating CN firmware

### Factory Reset
After factory reset, simply re-run the deployment script. All fixes will be reapplied.

### Backup
Keep this repository backed up. It contains everything needed to unlock the router after any reset or firmware update.

---

## Support

### Common Issues

**VPN options not visible after unlock:**
- Clear browser cache (Cmd+Shift+R or Ctrl+Shift+R)
- Wait 2 minutes for services to fully restart
- Check `/etc/rc.local` exists and is executable

**VPN connects but no internet:**
- Check if DCO is disabled in config
- Verify routing table: `ip route show`
- Check firewall: `iptables -L -n`

See [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for more details.

---

## Technical Details

For in-depth explanation of how the unlock works, see [TECHNICAL-DETAILS.md](docs/TECHNICAL-DETAILS.md).

---

## Credits

Developed for GL-BE3600 CN firmware 4.8.1 region unlock and VPN stability.

**Last Updated**: January 4, 2026  
**Firmware Version**: 4.8.1  
**Status**: Stable and tested
