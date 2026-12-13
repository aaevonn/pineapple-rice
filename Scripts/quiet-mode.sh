#!/usr/bin/env bash
# fan-unstick: if the fan lingers while temp1 is cool, bounce the platform profile.
# Run: sudo ./fan-unstick.sh

PP=/sys/firmware/acpi/platform_profile
COOL=43        # only act when temp1 is at/below this (°C)
WAIT=8         # fan must be on + cool for this many seconds first
ALT=performance

for d in /sys/class/hwmon/hwmon*; do [ "$(cat $d/name)" = dell_smm ] && SMM=$d; done
[ -z "$SMM" ] && { echo "dell_smm not found"; exit 1; }
[ -e "$PP" ] || { echo "no platform_profile"; exit 1; }

n=0
while true; do
  t=$(( $(cat $SMM/temp1_input) / 1000 ))
  f=$(cat $SMM/fan1_input)
  if [ "$f" -gt 0 ] && [ "$t" -le "$COOL" ]; then n=$((n+1)); else n=0; fi
  if [ $n -ge $WAIT ]; then
    orig=$(cat $PP)
    echo $ALT > $PP; sleep 2; echo "$orig" > $PP
    echo "bounced profile ($orig -> $ALT -> $orig) at temp1=${t}C fan=${f}"
    n=0; sleep 5
  fi
  sleep 1
done
