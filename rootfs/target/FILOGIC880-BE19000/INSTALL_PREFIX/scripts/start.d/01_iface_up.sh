#!/bin/sh

# enable wifi radios 2.4GHz, 5GHz and 6 GHz
ip link set dev ra0 up;
ip link set dev rai0 up;
ip link set dev rax0 up;

# enable eth2 and load driver for Aquantia AQR113C
ip link set dev eth2 up;
