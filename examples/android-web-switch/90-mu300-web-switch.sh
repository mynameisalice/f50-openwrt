#!/system/bin/sh
(
  export PATH="/system/bin:/system/xbin:/vendor/bin"
  BB="/data/adb/magisk/busybox"
  BASE="/data/adb/mu300-web-switch"
  LOG="$BASE/service.log"
  ADDR="192.168.0.1:8088"

  i=0
  while [ "$i" -lt 90 ]; do
    if ip -4 addr show dev br0 2>/dev/null | "$BB" grep -q '192\.168\.0\.1/'; then
      break
    fi
    i=$((i + 1))
    sleep 2
  done

  for p in $("$BB" pidof busybox 2>/dev/null); do
    if "$BB" tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null | "$BB" grep -q "httpd -p $ADDR"; then
      kill "$p" 2>/dev/null
    fi
  done

  "$BB" httpd -p "$ADDR" -h "$BASE/www" -c "$BASE/httpd.conf"
  echo "$(date '+%Y-%m-%d %H:%M:%S') started httpd on $ADDR (rc=$?)" >> "$LOG"
) >/dev/null 2>&1 </dev/null &
