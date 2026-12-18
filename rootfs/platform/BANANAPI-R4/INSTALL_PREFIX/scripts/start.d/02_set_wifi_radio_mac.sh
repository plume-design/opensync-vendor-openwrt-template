#!/bin/sh

# Set WiFi radio MAC addresses based on eth0 MAC + offset
# BPI-R4 has mt7996 tri-band: phy0 (2.4G), phy1 (5G), phy2 (6G)

increment_mac() {
    mac=$1
    offset=$2
    if [ "$mac" != "ff:ff:ff:ff:ff:ff" ]; then
        mac_prefix=$(echo "$mac" | cut -d ':' -f 1-3)
        mac_parts=$(echo "$mac" | tr ':' ' ')

        carry=0
        i=6
        while [ $i -gt 3 ]; do
            part=$(echo "$mac_parts" | cut -d' ' -f$i)
            decimal_value=$(printf "%d" "0x$part")

            if [ $i -eq 6 ]; then
               decimal_value=$((decimal_value + offset))
            fi
            decimal_value=$(( (decimal_value + carry) % 256 ))

            if [ "$decimal_value" -eq 0 ]; then
                carry=1
                hex_value="00"
            else
                carry=0
                hex_value=$(printf "%02x" "$decimal_value")
            fi

            if [ $i -eq 6 ]; then
                idx6_hex=$hex_value
            elif [ $i -eq 5 ]; then
                idx5_hex=$hex_value
            else
                idx4_hex=$hex_value
            fi

            i=$((i - 1))
        done

        new_mac="$mac_prefix:$idx4_hex:$idx5_hex:$idx6_hex"
        echo "$new_mac"
    else
        echo "ETH_MAC $ETH_MAC is invalid"
    fi
}

WIFI_PHY_INTERFACE="phy0 phy1 phy2"
ETH_MAC=$(cat /sys/class/net/eth0/address)

i=1
for WIFI_PHY_IFTF in $WIFI_PHY_INTERFACE
do
    if [ -f "/sys/class/ieee80211/$WIFI_PHY_IFTF/macaddress" ]; then
        MAC_WIFI_TEMP=$(increment_mac $ETH_MAC $i)
        echo $MAC_WIFI_TEMP > "/sys/class/ieee80211/$WIFI_PHY_IFTF/macaddress"
    fi
    i=$((i + 1))
done
