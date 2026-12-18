#!/bin/sh
# BPI-R4: derive stable HWMACADDRESS from eth0 (SoC EEPROM MAC).
# Presence of this file causes 00_environment_mfg_helper.sh to exit early.

HWMACADDRESS=$(cat /sys/class/net/eth0/address 2>/dev/null | tr '[a-z]' '[A-Z]')
if [ -z "$HWMACADDRESS" ]; then
    # Fallback: read from boot log (should never happen on BPI-R4)
    HWMACADDRESS="000000000000"
fi

MANUFACTUREROUI=$(echo "$HWMACADDRESS" | tr -d ':' | cut -c1-6)
SERIALNUMBER="SN$(echo "$HWMACADDRESS" | tr -d ':')"

MANUFACTURER=$(awk -F',' '{print $1}' /tmp/sysinfo/board_name 2>/dev/null)
PRODUCTCLASS=$(awk -F',' '{print $2}' /tmp/sysinfo/board_name 2>/dev/null)
MODELNAME=$(cat /tmp/sysinfo/model 2>/dev/null)
HARDWAREVERSION=$(awk '$1 ~ /DISTRIB_TARGET/' /etc/openwrt_release 2>/dev/null | cut -d "'" -f2)

echo "export HWMACADDRESS=\"$HWMACADDRESS\"" >> /var/etc/environment
echo "export MANUFACTUREROUI=\"$MANUFACTUREROUI\"" >> /var/etc/environment
echo "export SERIALNUMBER=\"$SERIALNUMBER\"" >> /var/etc/environment
echo "export MANUFACTURER=\"$MANUFACTURER\"" >> /var/etc/environment
echo "export PRODUCTCLASS=\"$PRODUCTCLASS\"" >> /var/etc/environment
echo "export MODELNAME=\"$MODELNAME\"" >> /var/etc/environment
echo "export HARDWAREVERSION=\"$HARDWAREVERSION\"" >> /var/etc/environment
