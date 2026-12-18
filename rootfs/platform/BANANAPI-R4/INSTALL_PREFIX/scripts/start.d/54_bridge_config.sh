#!/bin/sh

# Flush any leftover nftables/iptables rules (fw4 is disabled at boot,
# but clean slate in case something leaked)
nft flush ruleset 2>/dev/null
iptables -F 2>/dev/null
iptables -X 2>/dev/null
iptables -P INPUT ACCEPT
iptables -P FORWARD ACCEPT
iptables -P OUTPUT ACCEPT

# BPI-R4: Skip bridge setup if br-lan already exists (restart case)
if [ -d /sys/class/net/br-lan/bridge ]; then
    echo "br-lan already exists, skipping bridge setup"
    return 0 2>/dev/null || exit 0
fi

mac_set_local_bit()
{
    local MAC="$1"
    printf "%02X:%s" $(( 0x${MAC%%:*} | 0x2 )) "${MAC#*:}"
}

mac_get()
{
    ifconfig "$1" | grep -o -E '([A-F0-9]{2}:){5}[A-F0-9]{2}'
}

ETH_BRIDGE_MAC=$(mac_set_local_bit $(mac_get eth0))

# Bring up DSA ports first (triggers eth0 trunk negotiation)
ip link set wan up
ip link set lan1 up
ip link set lan2 up
ip link set lan3 up
sleep 2

# Create and configure bridge
brctl addbr br-lan
ip link set br-lan address "$ETH_BRIDGE_MAC"
brctl addif br-lan lan1
brctl addif br-lan lan2
brctl addif br-lan lan3
ip link set dev br-lan up

echo "Enabling bridge netfilter on br-lan"
echo 1 > /sys/devices/virtual/net/br-lan/bridge/nf_call_iptables
echo 1 > /sys/devices/virtual/net/br-lan/bridge/nf_call_ip6tables
