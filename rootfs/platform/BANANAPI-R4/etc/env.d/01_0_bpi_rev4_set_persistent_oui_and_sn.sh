#!/bin/sh
# BPI-R4: override MANUFACTUREROUI + SERIALNUMBER from MT7988 OTP fuse.
#
# Runs after 00_environment_common.sh (which sets eth0-derived defaults).
# Reading the same OTP path as PRPL/RDK gives an identical EID across all OSes:
#   os::7E0C43-<32-hex-chars>
#
# OTP_OUI 7E0C43 is the MediaTek Jaguar locally-administered OUI, hardcoded by
# design so every BPI-R4 shares the same OUI regardless of eth0 MAC assignment.
#
# OTP offset 0x140, 16 bytes -> 32 hex chars = per-device serial number burned
# at factory; identical to what PRPL/RDK read from the same nvmem path.

OTP_NVMEM="/sys/bus/nvmem/devices/nvmem0/nvmem"
OTP_OUI="7E0C43"
ENV_FILE="/var/etc/environment"

OTP_SN=$(dd if="$OTP_NVMEM" bs=1 skip=$((0x140)) count=16 2>/dev/null \
          | hexdump -e '1/4 "%08x"')

if [ -z "$OTP_SN" ] || [ "$OTP_SN" = "00000000000000000000000000000000" ]; then
    # OTP not programmed or nvmem unavailable — keep eth0-derived defaults
    return 0 2>/dev/null || exit 0
fi

sed -i "s/^\(export MANUFACTUREROUI=\).*/\1\"$OTP_OUI\"/" "$ENV_FILE"
sed -i "s/^\(export SERIALNUMBER=\).*/\1\"$OTP_SN\"/"     "$ENV_FILE"
