#!/usr/bin/env bash
# lab-silent: BIOS fan control off, fan held off while cool, CPU throttled to stay cool.
# Run: nix shell nixpkgs#dell-bios-fan-control -c sudo ./lab-silent.sh
# Ctrl+C restores everything.

PS=/sys/devices/system/cpu/intel_pstate
FAN_ON_T1=58;  FAN_ON_CORE=82     # fan turns on (low) at/above either
FAN_HIGH_T1=66; FAN_HIGH_CORE=92  # fan goes high at/above either
FAN_OFF_T1=48; FAN_OFF_CORE=70    # fan allowed off again below both

find_hwmon() { for d in /sys/class/hwmon/hwmon*; do [ "$(cat $d/name)" = "$1" ] && echo $d && return; done; }
SMM=$(find_hwmon dell_smm); CORE=$(find_hwmon coretemp)
{ [ -z "$SMM" ] || [ -z "$CORE" ]; } && { echo "sensor not found"; exit 1; }

dell-bios-fan-control 0 || { echo "couldn't disable BIOS fan control, paste this error"; exit 1; }
restore() { echo 100 > $PS/max_perf_pct; echo 0 > $PS/no_turbo; dell-bios-fan-control 1; echo restored; exit; }
trap restore INT TERM EXIT

fan=0
while true; do
  t=$(( $(cat $SMM/temp1_input) / 1000 ))
  c=$(( $(cat $CORE/temp1_input) / 1000 ))

  # fan state with hysteresis
  if   [ $t -ge $FAN_HIGH_T1 ] || [ $c -ge $FAN_HIGH_CORE ]; then fan=2
  elif [ $t -ge $FAN_ON_T1 ]   || [ $c -ge $FAN_ON_CORE ];   then [ $fan -eq 0 ] && fan=1
  elif [ $t -le $FAN_OFF_T1 ] && [ $c -le $FAN_OFF_CORE ];   then fan=0
  fi
  case $fan in 0) echo 0 > $SMM/pwm1;; 1) echo 128 > $SMM/pwm1;; 2) echo 255 > $SMM/pwm1;; esac

  # CPU throttle by core temp, so the fan rarely needs to run
  if   [ $c -ge 80 ]; then cap=25
  elif [ $c -ge 70 ]; then cap=35
  elif [ $c -ge 60 ]; then cap=60
  else cap=100; fi
  echo $cap > $PS/max_perf_pct
  [ $cap -lt 100 ] && echo 1 > $PS/no_turbo || echo 0 > $PS/no_turbo

  echo "temp1=$t core=$c fan_state=$fan rpm=$(cat $SMM/fan1_input) cap=$cap%"
  sleep 0.5
done
