# GL-BE3600 Firmware Information

## Tested Firmware Version

**Firmware Version**: 4.8.1  
**Region**: CN (China)  
**Release Date**: Unknown  
**Architecture**: IPQ5332/AP-MI04.1  
**Hardware Variant**: C2 (China market)

---

## Firmware Details

### Model Information
```
Full Model: GL.iNet BE3600, Inc. IPQ5332/AP-MI04.1-C2
Board Name: qcom,ipq5332-ap-mi04.1-c2
Chipset: Qualcomm IPQ5332
WiFi: WiFi 6E (802.11ax)
```

### Firmware Components
- **Kernel**: Linux (OpenWrt-based)
- **Web UI**: gl-ui (Vue.js application)
- **OpenVPN**: 2.6.12 (with DCO support)
- **WireGuard**: Included
- **VPN Packages**: gl-sdk4-ovpn-client, gl-sdk4-ovpn-server, gl-sdk4-ui-vpndashboard

---

## Region Lock Mechanism

### How CN Firmware Locks Features

1. **Hardware Identifier**: C2 suffix in model name
2. **Board Name**: c2 suffix in board_name
3. **Country Code**: Hardcoded to "CN" in factory partition
4. **Web UI**: JavaScript checks model/board_name for C2 variant
5. **VPN Features**: Hidden if C2 variant detected

### What Gets Locked
- ✗ VPN menu (OpenVPN, WireGuard)
- ✗ VPN Dashboard
- ✗ Some WiFi channels (depending on region)
- ✗ Firmware update options (CN firmware only)

---

## Unlock Compatibility

### ✅ Confirmed Working
- **Firmware**: 4.8.1 (CN)
- **Hardware**: GL-BE3600 C2 variant
- **Features Unlocked**: All VPN features, full WiFi channels

### ⚠️ Untested But Likely Compatible
- Other 4.x CN firmware versions
- May work with minor adjustments

### ❌ Not Compatible
- Global firmware (already unlocked, no need)
- Firmware versions below 4.0 (different structure)
- Other GL.iNet models (different unlock method needed)

---

## Firmware Update Considerations

### Updating CN Firmware
⚠️ **WARNING**: Updating to newer CN firmware will:
- Re-lock the router
- Require re-running the unlock script
- May change web UI structure (breaking unlock)

**Recommendation**: Stay on 4.8.1 unless critical security update.

### Switching to Global Firmware
✅ **RECOMMENDED**: Flash global firmware instead:
1. Download from https://dl.gl-inet.com/
2. Flash via admin panel (System → Upgrade)
3. No unlock needed (already unlocked)
4. Access to global firmware updates

**Note**: Switching to global firmware is a one-way process. You cannot go back to CN firmware without factory reset.

---

## Known Issues with 4.8.1 CN Firmware

### OpenVPN DCO (Data Channel Offload)
- **Issue**: Kernel crashes and connection instability
- **Cause**: DCO implementation bug in firmware
- **Fix**: Disable DCO in client configs (`disable-dco` option)
- **Status**: Fixed by our unlock script

### Country Code API Response
- **Issue**: API returns "CN" even after unlock
- **Cause**: Hardcoded in factory partition (read-only)
- **Fix**: JavaScript intercepts and replaces CN→US
- **Status**: Fixed by our unlock script

### Model String C2 Suffix
- **Issue**: Web UI hides VPN features if C2 detected
- **Cause**: Hardware variant identifier
- **Fix**: Override model and board_name in tmpfs
- **Status**: Fixed by our unlock script

---

## Firmware File Structure

### Key Files Modified by Unlock

```
/etc/rc.local                    # Persistent unlock script (runs on boot)
/etc/board.json                  # Board configuration (patched to remove C2)
/tmp/sysinfo/model               # Model string (overridden)
/tmp/sysinfo/board_name          # Board name (overridden)
/www/country-override.js         # JavaScript API interceptor
/www/gl_home.html                # Web UI HTML (loads override script)
/etc/openvpn/profiles/*/         # OpenVPN configs (patched for DCO)
```

### Files NOT Modified
- `/proc/device-tree/model` (read-only, kernel-level)
- Factory partition (read-only)
- Bootloader (untouched)

---

## Downgrade/Upgrade Path

### Safe Upgrade Path
```
4.8.1 CN (locked) 
  → Apply unlock script
  → 4.8.1 CN (unlocked)
  → Flash global firmware
  → Latest global firmware (permanently unlocked)
```

### Unsafe Upgrade Path
```
4.8.1 CN (unlocked)
  → Update to 4.9.x CN
  → Router re-locked
  → Must re-run unlock script
```

---

## Firmware Verification

### Check Current Firmware Version
```bash
# SSH to router
ssh root@192.168.8.1

# Check firmware version
cat /etc/glversion
# Output: 4.8.1

# Check if CN firmware
uci show glconfig.general.country
# Output: glconfig.general.country='CN' (before unlock)
# Output: glconfig.general.country='US' (after unlock)

# Check model
cat /tmp/sysinfo/model
# Before unlock: GL.iNet BE3600, Inc. IPQ5332/AP-MI04.1-C2
# After unlock:  GL.iNet BE3600, Inc. IPQ5332/AP-MI04.1
```

---

## Future Firmware Updates

### If GL.iNet Releases New CN Firmware

1. **Test on backup router first** (if available)
2. **Check if unlock still works**
3. **Document any changes needed**
4. **Update this repository**

### If Web UI Structure Changes

The unlock may break if:
- JavaScript file names change (e.g., `app.73f13df2.js` → `app.XXXXXXXX.js`)
- API response structure changes
- Model detection logic changes

**Solution**: Update `gl_home.html` with new JavaScript filename.

---

## Recommended Firmware Strategy

### For Stability
- **Stay on 4.8.1 CN** with unlock applied
- Only update for critical security patches
- Re-run unlock after any update

### For Latest Features
- **Flash global firmware**
- No unlock needed
- Access to latest updates
- Better long-term support

---

## Firmware Resources

### Official Sources
- **GL.iNet Downloads**: https://dl.gl-inet.com/
- **GL.iNet Forum**: https://forum.gl-inet.com/
- **Firmware Changelog**: https://docs.gl-inet.com/router/en/4/release_notes/

### Community Resources
- **OpenWrt Wiki**: https://openwrt.org/
- **GL.iNet GitHub**: https://github.com/gl-inet/

---

**Last Updated**: January 4, 2026  
**Firmware Tested**: 4.8.1 (CN)  
**Unlock Status**: Stable and working
