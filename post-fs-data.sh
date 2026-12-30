#!/system/bin/sh
# Sets persist.sys.ce.version in memory only (no write to /data/property),
# causing HighlightController.checkRooted() to return early before calling RUtils.
if [ -x /data/adb/magisk/magisk ]; then
  /data/adb/magisk/magisk resetprop -n persist.sys.ce.version true
else
  resetprop -n persist.sys.ce.version true
fi
