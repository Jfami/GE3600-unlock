# GL-BE3600 Region Unlock - Deployment Guide

Step-by-step instructions to unlock GL-BE3600 router and enable VPN features.

---

## Prerequisites

### Required Information
- **Router IP**: Default `192.168.8.1` (or your custom IP)
- **Router Password**: Your admin password
- **SSH Access**: Enabled (default on GL.iNet routers)

### Required Software
- **macOS/Linux**: `sshpass` installed
  ```bash
  # macOS
  brew install sshpass
  
  # Linux
  sudo apt-get install sshpass
  ```

---

## Method 1: Automated Deployment (Recommended)

### Step 1: Clone Repository
```bash
cd ~/Development
git clone <repository-url> GE3600
cd GE3600
```

### Step 2: Run Deployment Script
```bash
./scripts/deploy.sh 192.168.8.1 YOUR_PASSWORD
```

### Step 3: Verify
1. Open browser: `http://192.168.8.1`
2. Clear cache: `Cmd+Shift+R` (Mac) or `Ctrl+Shift+R` (Windows)
3. Check for VPN menu in admin panel

**Done!** The router is now unlocked.

---

## Method 2: Manual Deployment

### Step 1: Connect to Router
```bash
ssh root@192.168.8.1
# Enter password when prompted
```

### Step 2: Deploy rc.local Script
```bash
cat > /etc/rc.local << 'EOF'
#!/bin/sh -e
# GL-BE3600 Region Unlock - Persistent Script
# Firmware: 4.8.1 (CN)

# WiFi and firmware settings
uci set wireless.wifi0.country='US' 2>/dev/null
uci set wireless.wifi1.country='US' 2>/dev/null
uci set glconfig.general.region_lock='0' 2>/dev/null
uci set glconfig.general.country='US' 2>/dev/null
uci set uhttpd.defaults.country='US' 2>/dev/null
uci commit wireless 2>/dev/null
uci commit glconfig 2>/dev/null
uci commit uhttpd 2>/dev/null

# Override model and board_name to remove C2 variant
echo 'GL.iNet BE3600, Inc. IPQ5332/AP-MI04.1' > /tmp/sysinfo/model
echo 'qcom,ipq5332-ap-mi04.1' > /tmp/sysinfo/board_name

# Patch board.json to remove C2 variant
sed -i 's/-c2//g' /etc/board.json
sed -i 's/-C2//g' /etc/board.json

# Create JavaScript override for web UI
cat > /www/country-override.js << 'EOFJS'
(function() {
    const originalOpen = XMLHttpRequest.prototype.open;
    const originalSend = XMLHttpRequest.prototype.send;
    
    XMLHttpRequest.prototype.open = function(method, url, ...args) {
        this._url = url;
        return originalOpen.apply(this, [method, url, ...args]);
    };
    
    XMLHttpRequest.prototype.send = function(...args) {
        this.addEventListener('load', function() {
            if (this.responseText && this.responseText.includes('country_code')) {
                Object.defineProperty(this, 'responseText', {
                    writable: true,
                    value: this.responseText.replace(/"country_code":"CN"/g, '"country_code":"US"')
                });
                Object.defineProperty(this, 'response', {
                    writable: true,
                    value: this.responseText
                });
            }
        });
        return originalSend.apply(this, args);
    };
    
    const originalFetch = window.fetch;
    window.fetch = function(...args) {
        return originalFetch.apply(this, args).then(response => {
            const clonedResponse = response.clone();
            return clonedResponse.text().then(text => {
                if (text.includes('country_code')) {
                    const modifiedText = text.replace(/"country_code":"CN"/g, '"country_code":"US"');
                    return new Response(modifiedText, {
                        status: response.status,
                        statusText: response.statusText,
                        headers: response.headers
                    });
                }
                return response;
            });
        });
    };
    
    console.log('✓ Aggressive country code override active');
})();
EOFJS

# Patch HTML to load override before app.js
cat > /www/gl_home.html << 'EOFHTML'
<!DOCTYPE html><html lang=""><head><meta charset="utf-8"><meta name="robots" content="noindex, nofollow"><meta http-equiv="Cache-Control" content="no-cache,no-store,must-revalidate"><meta http-equiv="pragma" content="no-cache"><meta http-equiv="expires" content="0"><meta http-equiv="X-UA-Compatible" content="IE=edge"><meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,minimum-scale=1,user-scalable=no"><title>Admin Panel</title><script src="/country-override.js"></script><link href="/js/app.73f13df2.js" rel="preload" as="script"></head><body><noscript><strong>We're sorry but gl-ui doesn't work properly without JavaScript enabled. Please enable it to continue.</strong></noscript><div id="app"></div><script src="/js/app.73f13df2.js"></script></body></html>
EOFHTML

wifi reload 2>/dev/null
exit 0
EOF

chmod +x /etc/rc.local
```

### Step 3: Execute Unlock Script
```bash
/etc/rc.local
```

### Step 4: Restart Services
```bash
/etc/init.d/uhttpd restart
/etc/init.d/rpcd restart
```

### Step 5: Verify Unlock
```bash
# Check WiFi region
uci show wireless | grep country
# Should show: wireless.wifi0.country='US'

# Check region lock
uci show glconfig.general.region_lock
# Should show: glconfig.general.region_lock='0'

# Check model
cat /tmp/sysinfo/model
# Should show: GL.iNet BE3600, Inc. IPQ5332/AP-MI04.1 (no C2)

# Check board name
cat /tmp/sysinfo/board_name
# Should show: qcom,ipq5332-ap-mi04.1 (no c2)
```

### Step 6: Verify in Web UI
1. Open browser: `http://192.168.8.1`
2. Clear browser cache: `Cmd+Shift+R` or `Ctrl+Shift+R`
3. Check admin panel for VPN menu

---

## VPN Configuration (OpenVPN)

### After Uploading VPN Config

If you upload an OpenVPN config and experience connection issues:

```bash
# SSH to router
ssh root@192.168.8.1

# Find your VPN profile
find /etc/openvpn/profiles -name "*.ovpn"

# Patch the config to disable DCO
# Replace /etc/openvpn/profiles/XXXXX/your-config.ovpn with actual path
sed -i '/^verb 3/a disable-dco' /etc/openvpn/profiles/XXXXX/your-config.ovpn

# Restart OpenVPN
/etc/init.d/openvpn restart
```

**Or use the automated patcher:**
```bash
./openvpn/client-config-patch.sh 192.168.8.1 YOUR_PASSWORD
```

---

## After Factory Reset

If you factory reset the router:

1. **Wait for router to boot** (2-3 minutes)
2. **Reconnect to router WiFi**
3. **Run deployment script again**:
   ```bash
   cd ~/Development/GE3600
   ./scripts/deploy.sh 192.168.8.1 YOUR_NEW_PASSWORD
   ```

All settings will be restored automatically.

---

## After Firmware Update

⚠️ **WARNING**: Updating to CN firmware will re-lock the router.

### If You Must Update:
1. **Flash global firmware** instead of CN firmware
2. **Or** re-run deployment script after CN firmware update

### To Update Safely:
1. Download **global firmware** from https://dl.gl-inet.com/
2. Flash via admin panel: System → Upgrade → Local Upgrade
3. **Uncheck** "Keep Settings" (clean install)
4. After flash, re-run deployment script

---

## Troubleshooting

### VPN Menu Not Visible
1. Clear browser cache completely
2. Try incognito/private window
3. Wait 2 minutes for services to restart
4. Check browser console (F12) for "country code override active" message

### VPN Connects But No Internet
1. Check if DCO is disabled in config
2. Run OpenVPN patcher script
3. Check routing: `ip route show`
4. Restart VPN: `/etc/init.d/openvpn restart`

### Changes Don't Persist After Reboot
1. Verify `/etc/rc.local` exists: `ls -la /etc/rc.local`
2. Verify it's executable: `chmod +x /etc/rc.local`
3. Check if it runs on boot: `cat /etc/rc.local`

### SSH Connection Refused
1. Verify router IP: `ping 192.168.8.1`
2. Check if SSH is enabled in admin panel
3. Try default IP if you changed it

---

## Verification Checklist

After deployment, verify these settings:

- [ ] WiFi Region: `US` (not `CN`)
- [ ] Region Lock: `0` (disabled)
- [ ] Model: No `C2` suffix
- [ ] Board Name: No `c2` suffix
- [ ] VPN Menu: Visible in admin panel
- [ ] Browser Console: Shows "country code override active"
- [ ] `/etc/rc.local`: Exists and executable
- [ ] Services: uhttpd and rpcd restarted

---

## Support Files

All files needed for deployment are in this repository:

- `scripts/rc.local` - Main unlock script
- `scripts/country-override.js` - JavaScript API interceptor
- `scripts/gl_home.html` - Patched web UI HTML
- `scripts/deploy.sh` - Automated deployment
- `openvpn/client-config-patch.sh` - VPN stability patcher

Keep this repository backed up for future use.
