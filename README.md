# ColorOS 5.2 Root Banner Disabler

Removes the persistent **`"Rooting of your phone has been detected"`** status-bar banner on rooted Oppo devices running stock **ColorOS 5.2** — without modifying `SystemUI.apk`, patching `.vdex`/`.odex` files, or using LSPosed/Xposed modules.

---

## Tested Environment

* **Device:** Oppo A5s (`CPH1909`)
* **ROM:** Stock ColorOS 5.2 (Android 8.1)
* **Root:** Magisk

> **Note for other ColorOS models/versions:** This relies on a property check inside `SystemUI` that may behave differently or be used elsewhere on other ColorOS builds. Run the [Side-Effect Check](#checking-for-side-effects-other-devices) before applying it permanently.

---

## How It Works

In `SystemUI` (`com.oppo.systemui.policy.highlight.HighlightController`), ColorOS runs `checkRooted()` on startup and on every `android.hardware.usb.action.USB_STATE` broadcast. It spawns a background thread that calls `RUtils.OppoRUtilsCompareSystemMD5()`, and if it returns `-1`, it sets bit `64` (`HIGHLIGHT_MODE_ROOT`) in `sMode` to show the red banner and non-cancelable OTA warning dialog.

However, `checkRooted()` has a built-in early return:

```java
// HighlightController.java
public void checkRooted() {
    if (FeatureOption.IS_CTA_SUPPORT || !(!FeatureOption.IS_CE_SUPPORT)) {
        return;
    }
    // spawns thread calling RUtils.OppoRUtilsCompareSystemMD5()
}
````

And `FeatureOption.java` reads `IS_CE_SUPPORT` directly from a system property:

```java
// FeatureOption.java
IS_CE_SUPPORT = SystemProperties.getBoolean("persist.sys.ce.version", false);
```

When `persist.sys.ce.version` is set to `true`, `checkRooted()` exits immediately before calling `RUtils`, so the banner is never triggered.

- **Why not** **`IS_CTA_SUPPORT`****?** `IS_CTA_SUPPORT` is also used by call recording and `SignalClusterView`, so enabling it introduces side effects.
- **Why not** **`SystemUI`** **/ LSPosed patching?** `SystemUI` is odexed and platform-signed, and `OppoRUtilsCompareSystemMD5` lives in `boot-framework.vdex` / `services.vdex` communicating with the live `oppo.com.IRUtils` binder service. Patching APKs/VDEX or hooking broadly with LSPosed easily causes bootloops on ColorOS 5.2.
- **Why** **`mRootHighlightColor`** **still works elsewhere:** Error Code, Remote Manager, and SOS Helper modes reuse `mRootHighlightColor` as their warning-red color; skipping `checkRooted()` leaves them unaffected.

---

## Installation Methods

### Method 1: Magisk Module (Recommended)

This module sets `persist.sys.ce.version=true` **in memory only** during `post-fs-data` using `resetprop -n` (it does **not** write to `/data/property`). That way, uninstalling or disabling the module cleanly reverts your device to stock on the next reboot.

1. Download the latest `coloros52-no-root-banner-v1.0.zip` from the **Releases** page.
2. Open **Magisk** → **Modules** → **Install from storage**.
3. Select the downloaded ZIP and flash it.
4. Reboot your phone.

**Verification:**

```sh
adb shell getprop persist.sys.ce.version
# Expected output: true
```

The root banner should be gone and should not return when plugging/unplugging a USB cable.

**Uninstall / Revert:**

Disable or remove the module in Magisk and reboot. Because `resetprop -n` does not write to `/data/property`, the property reverts automatically.

---

### Method 2: Manual Root Shell (No Module Needed)

If you prefer not to install a module, you can apply the property directly over ADB.

#### Temporary test (reverts on reboot)

```sh
adb shell
su
resetprop -n persist.sys.ce.version true
kill $(pidof com.android.systemui)
```

*(Wait 2–3 seconds for* *`SystemUI`* *to reload. Unplug and replug USB to confirm the banner stays gone.)*

#### Persistent (survives reboots)

```sh
adb shell 'su -c "setprop persist.sys.ce.version true"'
adb shell 'su -c "kill $(pidof com.android.systemui)"'
```

Because `persist.*` properties are saved under `/data/property`, this persists across reboots without Magisk running a script.

**Revert Method 2:**

```sh
adb shell 'su -c "resetprop --delete persist.sys.ce.version"'
# Or set it back to your original value (usually empty or false):
# adb shell 'su -c "setprop persist.sys.ce.version false"'
adb reboot
```

---

## Checking for Side Effects (Other Devices)

On the tested Oppo A5s (`CPH1909`, ColorOS 5.2), `persist.sys.ce.version` is referenced **only** inside `/system/priv-app/SystemUI/oat/arm64/SystemUI.vdex`.

If you are trying this on a different Oppo/ColorOS device or firmware version, run these commands first to record the original value and check whether any other system component reads it:

```sh
adb shell 'su -c "getprop persist.sys.ce.version"'
adb shell 'su -c "grep -ral \"persist.sys.ce.version\" /system/framework/ /system/priv-app/ /system/app/ /vendor/ /system/build.prop 2>/dev/null"'
```

---

## Building the Module from Source

To pack the flashable ZIP yourself (from inside the repo folder so `module.prop` stays at the root of the archive):

```sh
chmod +x post-fs-data.sh META-INF/com/google/android/update-binary
zip -r9 ../coloros52-no-root-banner-v1.0.zip . -x "*.git*" "README.md"
```

---

## Disclaimer

This project is intended for rooted device owners who want to dismiss a persistent warning banner on their own hardware. Always make sure you know how to access Magisk Safe Mode or remove modules via recovery before modifying boot-time properties.

