# GL-BE3600 Region Unlock - Troubleshooting Guide

Common issues and solutions for GL-BE3600 region unlock and VPN stability.

---

## VPN Features Not Visible

### Symptom
After running unlock script, VPN menu still not visible in admin panel.

### Solutions

**1. Clear Browser Cache**
```bash
# Hard refresh
Mac: Cmd + Shift + R
Windows/Linux: Ctrl + Shift + R

# Or use incognito/private window
```

**2. Wait for Services to Restart**
```bash
# Services need 1-2 minutes to fully restart
# Wait, then refresh browser
```

**3. Verify JavaScript Override Loaded**
```bash
# Open browser console (F12)
# Look for: "✓ Aggressive country code override active"
# If not present, override script didn't load
```

**4. Check rc.local Executed**
```bash
ssh root@192.168.8.1
cat /tmp/sysinfo/model
# Should show: GL.iNet BE3600, Inc. IPQ5332/AP-MI04.1 (no C2)
```

**5. Manually Restart Services**
```bash
ssh root@192.168.8.1
/etc/init.d/uhttpd restart
/etc/init.d/rpcd restart
```

---

## VPN Connects But No Internet

### Symptom
OpenVPN connects successfully but cannot access internet.

### Solutions

**1. Disable DCO**
```bash
ssh root@192.168.8.1
# Find your config
find /etc/openvpn/profiles -name "*.ovpn"

# Add disable-dco
sed -i '/^verb 3/a disable-dco' /etc/openvpn/profiles/XXXXX/config.ovpn

# Restart VPN
/etc/init.d/openvpn restart
```

**2. Check Routing**
```bash
ssh root@192.168.8.1
ip route show
# Should show VPN tunnel routes
```

**3. Check Firewall**
```bash
ssh root@192.168.8.1
iptables -L -n -v
# Verify VPN traffic allowed
```

**4. Test DNS**
```bash
ssh root@192.168.8.1
nslookup google.com
# Should resolve via VPN DNS
```

**5. Use Automated Patcher**
```bash
cd ~/Development/GE3600
./openvpn/client-config-patch.sh 192.168.8.1 YOUR_PASSWORD
```

---

## VPN Disconnects Frequently

### Symptom
VPN connects but drops connection every few minutes.

### Solutions

**1. Add Stability Options**
```bash
ssh root@192.168.8.1
# Edit your config
vi /etc/openvpn/profiles/XXXXX/config.ovpn

# Add these lines after 'verb 3':
disable-dco
ping 10
ping-restart 60
persist-key
persist-tun

# Restart VPN
/etc/init.d/openvpn restart
```

**2. Check Logs for DCO Errors**
```bash
ssh root@192.168.8.1
logread | grep -i dco
# If you see DCO errors, ensure disable-dco is in config
```

**3. Monitor Connection**
```bash
ssh root@192.168.8.1
logread -f | grep ovpnclient
# Watch for disconnect reasons
```

---

## Changes Don't Persist After Reboot

### Symptom
After reboot, router is locked again.

### Solutions

**1. Verify rc.local Exists**
```bash
ssh root@192.168.8.1
ls -la /etc/rc.local
# Should show: -rwxr-xr-x (executable)
```

**2. Verify rc.local Content**
```bash
ssh root@192.168.8.1
cat /etc/rc.local | head -20
# Should show unlock script
```

**3. Make Executable**
```bash
ssh root@192.168.8.1
chmod +x /etc/rc.local
```

**4. Test Manually**
```bash
ssh root@192.168.8.1
/etc/rc.local
# Should execute without errors
```

**5. Re-run Deployment**
```bash
cd ~/Development/GE3600
./scripts/deploy.sh 192.168.8.1 YOUR_PASSWORD
```

---

## SSH Connection Issues

### Symptom
Cannot SSH to router.

### Solutions

**1. Verify Router IP**
```bash
ping 192.168.8.1
# Should respond
```

**2. Check SSH Enabled**
```bash
# Login to web UI
# System → Administration → SSH Access
# Ensure enabled
```

**3. Try Default IP**
```bash
# If you changed IP, try default
ssh root@192.168.8.1
```

**4. Reset Network Settings**
```bash
# Factory reset router (last resort)
# Hold reset button 10 seconds
```

---

## Deployment Script Fails

### Symptom
`deploy.sh` exits with error.

### Solutions

**1. Check sshpass Installed**
```bash
which sshpass
# If not found:
brew install sshpass  # macOS
```

**2. Verify Password**
```bash
# Try manual SSH first
ssh root@192.168.8.1
# If password wrong, update it
```

**3. Check Router Reachable**
```bash
ping 192.168.8.1
# Must respond before deployment
```

**4. Run Manual Deployment**
```bash
# See DEPLOYMENT.md for manual steps
```

---

## Web UI Shows "CN" After Unlock

### Symptom
Admin panel still displays CN region badge.

### Solutions

**1. This is Normal (Cosmetic Only)**
```
The unlock works at functional level.
CN display is from read-only factory partition.
VPN features should still be visible.
```

**2. Verify Functional Unlock**
```bash
ssh root@192.168.8.1
uci show wireless | grep country
# Should show: US

# Check VPN menu visible in web UI
```

**3. Clear Browser Cache**
```bash
# Hard refresh to reload JavaScript
Cmd + Shift + R (Mac)
Ctrl + Shift + R (Windows)
```

---

## Firmware Update Re-locks Router

### Symptom
After firmware update, router is locked again.

### Solutions

**1. Expected Behavior**
```
CN firmware updates will re-lock the router.
This is normal and expected.
```

**2. Re-run Unlock**
```bash
cd ~/Development/GE3600
./scripts/deploy.sh 192.168.8.1 YOUR_PASSWORD
```

**3. Or Flash Global Firmware**
```bash
# Download global firmware from:
https://dl.gl-inet.com/

# Flash via web UI:
System → Upgrade → Local Upgrade
```

---

## JavaScript Override Not Loading

### Symptom
Browser console doesn't show "country code override active".

### Solutions

**1. Verify File Exists**
```bash
ssh root@192.168.8.1
ls -la /www/country-override.js
# Should exist
```

**2. Verify HTML Modified**
```bash
ssh root@192.168.8.1
cat /www/gl_home.html | grep country-override
# Should show: <script src="/country-override.js"></script>
```

**3. Check File Permissions**
```bash
ssh root@192.168.8.1
chmod 644 /www/country-override.js
chmod 644 /www/gl_home.html
```

**4. Restart Web Server**
```bash
ssh root@192.168.8.1
/etc/init.d/uhttpd restart
```

**5. Re-run rc.local**
```bash
ssh root@192.168.8.1
/etc/rc.local
/etc/init.d/uhttpd restart
```

---

## OpenVPN Config Upload Fails

### Symptom
Cannot upload OpenVPN config file.

### Solutions

**1. Check File Format**
```bash
# Must be .ovpn file
# Must contain valid OpenVPN directives
```

**2. Check File Size**
```bash
# Large configs may fail
# Try removing comments
```

**3. Upload via SSH**
```bash
scp config.ovpn root@192.168.8.1:/tmp/
ssh root@192.168.8.1
mkdir -p /etc/openvpn/profiles/custom
mv /tmp/config.ovpn /etc/openvpn/profiles/custom/
```

---

## Kernel Crashes / System Instability

### Symptom
Router crashes or reboots randomly.

### Solutions

**1. Disable DCO (Most Common Cause)**
```bash
ssh root@192.168.8.1
find /etc/openvpn/profiles -name "*.ovpn" -exec sed -i '/^verb 3/a disable-dco' {} \;
/etc/init.d/openvpn restart
```

**2. Check Logs**
```bash
ssh root@192.168.8.1
logread | grep -i "kernel panic\|crash\|bug"
```

**3. Factory Reset (Last Resort)**
```bash
# Hold reset button 10 seconds
# Then re-run unlock
```

---

## WiFi Channels Still Restricted

### Symptom
Cannot select certain WiFi channels.

### Solutions

**1. Verify WiFi Region**
```bash
ssh root@192.168.8.1
uci show wireless | grep country
# Should show: US
```

**2. Reload WiFi**
```bash
ssh root@192.168.8.1
wifi reload
```

**3. Check Hardware Limitations**
```bash
# Some channels may be hardware-limited
# Not all channels available on all hardware
```

---

## Performance Issues After Unlock

### Symptom
Router slower after unlock.

### Solutions

**1. This is Normal with DCO Disabled**
```
Disabling DCO moves encryption to userspace.
Slight performance decrease is expected.
Trade-off for stability.
```

**2. Optimize VPN Config**
```bash
# Use faster cipher
cipher AES-128-GCM  # Instead of AES-256-GCM

# Reduce compression
comp-lzo no
```

**3. Check CPU Usage**
```bash
ssh root@192.168.8.1
top
# Look for high CPU processes
```

---

## Getting Help

### Before Asking for Help

1. **Check this troubleshooting guide**
2. **Verify firmware version** (must be 4.8.1 CN)
3. **Run verification commands** (see DEPLOYMENT.md)
4. **Collect logs**:
   ```bash
   ssh root@192.168.8.1
   logread > /tmp/router-logs.txt
   ```

### Information to Provide

- Firmware version (`cat /etc/glversion`)
- Model (`cat /tmp/sysinfo/model`)
- Error messages (exact text)
- Steps to reproduce
- Logs (`logread`)

---

## Emergency Recovery

### If Router Becomes Unresponsive

**1. Soft Reboot**
```bash
ssh root@192.168.8.1 reboot
```

**2. Power Cycle**
```bash
# Unplug power
# Wait 10 seconds
# Plug back in
```

**3. Factory Reset**
```bash
# Hold reset button 10 seconds while powered on
# Router will reset to factory defaults
# Re-run unlock script after reset
```

**4. Failsafe Mode**
```bash
# Power on router
# Rapidly press reset button during boot
# LED will flash rapidly
# Connect via Ethernet
# SSH to 192.168.1.1
```

---

## Known Limitations

### Cannot Be Fixed by Unlock

1. **Hardware region lock** (if present in bootloader)
2. **Missing hardware features** (e.g., certain radio bands)
3. **Factory partition country code** (read-only)
4. **Regulatory restrictions** (legal compliance required)

### Can Be Fixed by Unlock

1. **VPN features hidden** ✓
2. **WiFi channels restricted** ✓
3. **Firmware region lock** ✓
4. **OpenVPN DCO crashes** ✓

---

**Last Updated**: January 4, 2026  
**Firmware Version**: 4.8.1 (CN)
