# GL-BE3600 Region Unlock - Technical Details

Deep dive into how the unlock works and why each component is necessary.

---

## Overview

The GL-BE3600 CN firmware uses multiple layers of region detection to lock VPN features. Our unlock addresses each layer systematically.

---

## Region Lock Layers

### Layer 1: WiFi Region Lock
**Location**: UCI wireless configuration  
**Detection**: `uci show wireless | grep country`  
**Lock Mechanism**: Restricts WiFi channels based on country code

**Unlock Method**:
```bash
uci set wireless.wifi0.country='US'
uci set wireless.wifi1.country='US'
uci commit wireless
```

**Why It Works**: OpenWrt's WiFi stack respects UCI configuration. Changing to 'US' unlocks full channel range.

---

### Layer 2: Firmware Region Lock
**Location**: `glconfig.general.region_lock`  
**Detection**: `uci show glconfig.general.region_lock`  
**Lock Mechanism**: Prevents firmware updates and feature access

**Unlock Method**:
```bash
uci set glconfig.general.region_lock='0'
uci commit glconfig
```

**Why It Works**: GL.iNet firmware checks this flag before enabling certain features.

---

### Layer 3: Hardware Model Identifier
**Location**: `/tmp/sysinfo/model` and `/tmp/sysinfo/board_name`  
**Detection**: Contains `C2` or `c2` suffix  
**Lock Mechanism**: Web UI JavaScript checks for C2 variant and hides VPN menu

**Original Values**:
```
model: GL.iNet BE3600, Inc. IPQ5332/AP-MI04.1-C2
board_name: qcom,ipq5332-ap-mi04.1-c2
```

**Unlock Method**:
```bash
echo 'GL.iNet BE3600, Inc. IPQ5332/AP-MI04.1' > /tmp/sysinfo/model
echo 'qcom,ipq5332-ap-mi04.1' > /tmp/sysinfo/board_name
```

**Why It Works**: Web UI reads from tmpfs (`/tmp/sysinfo/`), not from read-only factory partition. Overriding these files tricks the UI into thinking it's a global variant.

---

### Layer 4: board.json Configuration
**Location**: `/etc/board.json`  
**Detection**: Contains `-c2` or `-C2` in model/board identifiers  
**Lock Mechanism**: System info APIs read from this file

**Unlock Method**:
```bash
sed -i 's/-c2//g' /etc/board.json
sed -i 's/-C2//g' /etc/board.json
```

**Why It Works**: Removes C2 variant markers from system configuration file.

---

### Layer 5: API Country Code Response
**Location**: Factory partition (read-only)  
**Detection**: API returns `"country_code":"CN"`  
**Lock Mechanism**: Web UI JavaScript checks country_code and hides features

**Problem**: Cannot modify factory partition (read-only, requires hardware flash)

**Unlock Method**: JavaScript interception
```javascript
// Intercept XMLHttpRequest and fetch API
// Replace "country_code":"CN" with "country_code":"US" in responses
```

**Why It Works**: Intercepts API responses **before** the web UI processes them, effectively lying to the UI about the country code.

---

## Persistence Mechanism

### The Problem
All changes are in tmpfs (`/tmp/`) or UCI config, which reset on reboot.

### The Solution: `/etc/rc.local`
**Location**: `/etc/rc.local` (persistent storage)  
**Execution**: Runs on every boot before network services start  
**Purpose**: Re-applies all unlock changes automatically

**How It Works**:
1. Router boots
2. Kernel loads
3. Init system starts
4. `/etc/rc.local` executes (if exists and executable)
5. Our unlock script runs
6. All settings restored
7. Services start with unlocked configuration

---

## JavaScript Interception Deep Dive

### Why JavaScript Interception?

The factory partition contains hardcoded `country_code: CN` that cannot be changed without hardware modification. The web UI reads this via API calls and hides VPN features if CN is detected.

### How It Works

**1. Override XMLHttpRequest**
```javascript
const originalSend = XMLHttpRequest.prototype.send;
XMLHttpRequest.prototype.send = function(...args) {
    this.addEventListener('load', function() {
        if (this.responseText && this.responseText.includes('country_code')) {
            Object.defineProperty(this, 'responseText', {
                writable: true,
                value: this.responseText.replace(/"country_code":"CN"/g, '"country_code":"US"')
            });
        }
    });
    return originalSend.apply(this, args);
};
```

**2. Override fetch API**
```javascript
const originalFetch = window.fetch;
window.fetch = function(...args) {
    return originalFetch.apply(this, args).then(response => {
        return response.text().then(text => {
            if (text.includes('country_code')) {
                const modifiedText = text.replace(/"country_code":"CN"/g, '"country_code":"US"');
                return new Response(modifiedText, { /* ... */ });
            }
            return response;
        });
    });
};
```

**3. Load Before App**
Modified `/www/gl_home.html` to load override script **before** main app:
```html
<script src="/country-override.js"></script>
<script src="/js/app.73f13df2.js"></script>
```

**Execution Order**:
1. Browser loads HTML
2. `country-override.js` loads and overrides APIs
3. `app.js` loads (uses overridden APIs)
4. All API calls now return "US" instead of "CN"
5. VPN features become visible

---

## VPN Stability: DCO Issue

### The Problem

OpenVPN 2.6.12 includes Data Channel Offload (DCO) support, which offloads encryption to kernel module for better performance. However, the GL-BE3600's kernel implementation has bugs causing:
- Kernel crashes
- Connection drops
- Routing failures

**Error Logs**:
```
kernel: ovpnclient1: deleting peer with id 0, reason 1
daemon.err ovpnclient1[3603]: event_wait : Interrupted system call
```

### The Solution: Disable DCO

**Method 1: Add to client config**
```
disable-dco
```

**Method 2: Automated patching**
```bash
sed -i '/^verb 3/a disable-dco' /etc/openvpn/profiles/*/config.ovpn
```

**Why It Works**: Forces OpenVPN to use userspace encryption instead of kernel module, avoiding the buggy implementation.

**Additional Stability Options**:
```
ping 10                # Keepalive every 10 seconds
ping-restart 60        # Reconnect after 60s timeout
persist-key            # Don't re-read keys on restart
persist-tun            # Don't close/reopen TUN on restart
```

---

## File System Layout

### Read-Only Partitions
```
/proc/device-tree/     # Kernel device tree (read-only)
/rom/                  # SquashFS root filesystem (read-only)
Factory partition      # Hardware info, country code (read-only)
```

**Cannot Modify**: Requires hardware flash or bootloader access

### Writable Partitions
```
/etc/                  # Configuration (persistent)
/overlay/              # OverlayFS upper layer (persistent)
/tmp/                  # tmpfs (RAM, lost on reboot)
```

**Can Modify**: Our unlock targets these areas

---

## Why Each Component Is Necessary

### 1. WiFi Region (UCI)
**Without it**: WiFi channels remain restricted  
**With it**: Full channel access (1-11 on 2.4GHz, 36-165 on 5GHz)

### 2. Region Lock Flag
**Without it**: Firmware may still enforce restrictions  
**With it**: Firmware treats router as unlocked

### 3. Model Override
**Without it**: Web UI detects C2 variant and hides VPN menu  
**With it**: Web UI thinks it's global variant, shows all features

### 4. board.json Patch
**Without it**: System APIs return C2 variant info  
**With it**: Consistent model info across all APIs

### 5. JavaScript Interception
**Without it**: API returns CN country code, UI hides features  
**With it**: API appears to return US, UI shows all features

### 6. rc.local Persistence
**Without it**: All changes lost on reboot  
**With it**: Unlock survives reboots and firmware updates

### 7. DCO Disable
**Without it**: VPN crashes and disconnects  
**With it**: Stable VPN connections

---

## Security Implications

### What We Modify
- UCI configuration (user-level settings)
- tmpfs files (temporary, non-persistent)
- Web UI JavaScript (client-side only)
- OpenVPN configs (user configs)

### What We DON'T Modify
- Kernel
- Bootloader
- Factory partition
- Firmware binaries
- System libraries

### Security Impact
- ✅ No kernel modifications (safe)
- ✅ No bootloader changes (safe)
- ✅ Reversible (factory reset removes all changes)
- ✅ No hardware modification required
- ⚠️ JavaScript interception (client-side only, no security risk)

---

## Limitations

### What This Unlock CANNOT Do

1. **Change Hardware Region**: The physical hardware is still C2 variant
2. **Modify Factory Partition**: Country code in factory partition remains CN
3. **Enable Locked Hardware Features**: If hardware lacks certain radios/bands, unlock won't add them
4. **Bypass Regulatory Limits**: You're still responsible for legal WiFi usage in your country

### What This Unlock CAN Do

1. **Unlock VPN Features**: Full OpenVPN, WireGuard, VPN Dashboard access
2. **Unlock WiFi Channels**: Access to all channels allowed by hardware
3. **Remove Firmware Restrictions**: Disable region lock enforcement
4. **Persist Across Reboots**: All changes survive reboots
5. **Survive Firmware Updates**: Re-applies after CN firmware updates (via rc.local)

---

## Alternative Approaches (Not Used)

### 1. Flash Global Firmware
**Pros**: Permanent unlock, no scripts needed  
**Cons**: May void warranty, risk of brick, one-way process  
**Why Not Used**: User wants to keep CN firmware

### 2. Modify Factory Partition
**Pros**: True hardware-level unlock  
**Cons**: Requires hardware flash programmer, risk of brick, voids warranty  
**Why Not Used**: Too risky, unnecessary

### 3. Kernel Module Patching
**Pros**: Could fix DCO bugs  
**Cons**: Requires kernel recompilation, complex, risky  
**Why Not Used**: Simpler to just disable DCO

---

## Debugging Tools

### Check Unlock Status
```bash
# WiFi region
uci show wireless | grep country

# Region lock
uci show glconfig.general.region_lock

# Model (should not have C2)
cat /tmp/sysinfo/model

# Board name (should not have c2)
cat /tmp/sysinfo/board_name

# board.json (should not have c2)
cat /etc/board.json | grep model

# rc.local exists and executable
ls -la /etc/rc.local

# JavaScript override loaded
curl -s http://192.168.8.1/country-override.js | head -5
```

### Monitor VPN Connection
```bash
# OpenVPN logs
logread | grep ovpnclient

# Check for DCO errors
logread | grep -i dco

# Routing table
ip route show

# VPN interface
ifconfig ovpnclient1
```

---

## Future Improvements

### Potential Enhancements

1. **Auto-detect JavaScript filename**: Parse HTML to find current app.js filename
2. **Backup original files**: Keep backups before modification
3. **Health check endpoint**: API to verify unlock status
4. **Automatic DCO detection**: Detect and disable DCO automatically on config upload

### Known Issues to Fix

1. **JavaScript filename hardcoded**: If GL.iNet updates web UI, filename may change
2. **No rollback mechanism**: Factory reset is only way to revert
3. **Manual VPN config patching**: Should auto-patch on upload

---

**Last Updated**: January 4, 2026  
**Firmware Version**: 4.8.1 (CN)  
**Unlock Method**: Multi-layer software unlock with JavaScript interception
