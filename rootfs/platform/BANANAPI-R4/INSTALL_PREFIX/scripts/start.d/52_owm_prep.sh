# BPI-R4: MLO band split — create VIFs, align MACs, create ctrl dirs + symlinks.
#
# Design:
#   - All 12 VIFs (9 AP + 3 STA) are pre-created at boot as DOWN netdevs.
#   - VIFs are pinned to their radio using the native kernel multi-radio API:
#       iw phy phy0 interface add <vif> type <type> radios <index>
#     where index: 0=radio0/2.4G  1=radio1/5G  2=radio2/6G
#     This replaces the old two-step (create + ucode wdev_set_radio_mask).
#   - All 12 VIFs get unique MACs so OWM/OVSDB can populate Wifi_VIF_State for
#     ALL rows immediately, letting confsync settle before hostapd launches.
#     MAC layout (last byte b4-bf, all unique):
#       2.4G uses eth0 5-byte prefix (BASE):
#         b4=bhaul-sta-24  b5=b-ap-24  b6=home-ap-24  b7=onboard-ap-24
#       5G/6G STA VIFs use BASE with first byte XOR 0x04 (BASE56) to match
#       cloud-derived ACL entries; AP VIFs use BASE:
#         b8=bhaul-sta-50  b9=b-ap-50  ba=home-ap-50  bb=onboard-ap-50
#         bc=bhaul-sta-60  bd=b-ap-60  be=home-ap-60  bf=onboard-ap-60
#   - hostapd binds the pre-existing netdevs via interface=/bss= in the
#     multi-BSS config (works even if VIFs are already DOWN in the kernel).
#   - ip link set <vif> up is done by hostapd/wpa_supplicant at launch.
#   - All ctrl socket symlinks created here (not in C code).

create_vif() {
    local vif="$1"
    local radio="$2"   # radio index: 0=2.4G  1=5G  2=6G
    local type="${3:-__ap}"
    [ -d "/sys/class/net/$vif" ] && return 0
    # Use the native kernel multi-radio API to pin the VIF to the correct radio
    # at creation time. No ucode/wdev_set_radio_mask needed.
    iw phy phy0 interface add "$vif" type "$type" radios "$radio" 2>/dev/null || return 1
}

if true
then
    # Set default regulatory domain so 5G/6G channels are allowed before cloud connects.
    iw reg set GB 2>/dev/null || true

    # Pre-create ALL 12 VIFs pinned to their radio.
    # Secondary AP VIFs (home-ap-*, onboard-ap-*) must exist as kernel netdevs
    # at boot so OWM can synthesize Wifi_VIF_State for all cloud rows immediately.
    # hostapd binds them via bss= in the multi-BSS config (DOWN netdev is fine).
    create_vif b-ap-24       0
    create_vif home-ap-24    0
    create_vif onboard-ap-24 0
    create_vif b-ap-50       1
    create_vif home-ap-50    1
    create_vif onboard-ap-50 1
    create_vif b-ap-60       2
    create_vif home-ap-60    2
    create_vif onboard-ap-60 2

    # Create STA (backhaul) VIFs for extender mode.
    # type "managed" = station mode; pinned per radio.
    create_vif bhaul-sta-24  0  managed
    create_vif bhaul-sta-50  1  managed
    create_vif bhaul-sta-60  2  managed

    # Assign unique MACs to all 12 VIFs.
    # Two-pass: set temp MAC first to avoid conflicts, then assign real MACs.
    # 2.4G (radio0): eth0 5-byte prefix. STA VIFs on 5G/6G: first byte XOR 0x04
    # so they match the cloud-derived ACL entries (cloud uses XOR for radioMac50/60).
    BASE=$(cat /sys/class/net/eth0/address 2>/dev/null | sed 's/:[^:]*$//')
    if [ -n "$BASE" ]; then
        B0=$(printf "%02x" $((0x$(echo "$BASE" | cut -d: -f1) ^ 0x04)))
        BASE56="${B0}$(echo "$BASE" | cut -c3-)"

        for vif in bhaul-sta-24 b-ap-24 home-ap-24 onboard-ap-24 \
                   bhaul-sta-50 b-ap-50 home-ap-50 onboard-ap-50 \
                   bhaul-sta-60 b-ap-60 home-ap-60 onboard-ap-60; do
            ip link set $vif down 2>/dev/null || true
            ip link set $vif address 02:00:00:00:00:01 2>/dev/null || true
        done

        ip link set bhaul-sta-24   address "${BASE}:b4" 2>/dev/null || true
        ip link set b-ap-24        address "${BASE}:b5" 2>/dev/null || true
        ip link set home-ap-24     address "${BASE}:b6" 2>/dev/null || true
        ip link set onboard-ap-24  address "${BASE}:b7" 2>/dev/null || true
        ip link set bhaul-sta-50   address "${BASE56}:b8" 2>/dev/null || true
        ip link set b-ap-50        address "${BASE}:b9" 2>/dev/null || true
        ip link set home-ap-50     address "${BASE}:ba" 2>/dev/null || true
        ip link set onboard-ap-50  address "${BASE}:bb" 2>/dev/null || true
        ip link set bhaul-sta-60   address "${BASE56}:bc" 2>/dev/null || true
        ip link set b-ap-60        address "${BASE}:bd" 2>/dev/null || true
        ip link set home-ap-60     address "${BASE}:be" 2>/dev/null || true
        ip link set onboard-ap-60  address "${BASE}:bf" 2>/dev/null || true
    fi
fi
