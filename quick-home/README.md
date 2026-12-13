# Quick Home for Fire TV Stick 4K (2018)

This optional experiment brings an existing grid forward when Amazon Home takes
focus. It leaves Amazon Home enabled. The only hardware targeted is AFTMM
(mantis), Fire OS 6.7.1.1, incremental 0011644900484, API 25.

The source is [dumbtv home 1.13](https://github.com/humblemuzzu/dumbtv/tree/c958e1b78bdc64441fd2d5e14a5954e1b909818d/launcher)
plus [this patch](launcher.patch), under the [original MIT license](LICENSE.dumbtv).
The build uses its own package ID, tv.dumbtv.quickhome. It keeps the existing app
and its data intact. It does not install a DNS filter, declare an accessibility
service, request internet access or change any Fire OS package.

## Why a flash is possible

On the tested build Amazon Home has priority 950 and ordinary launchers have
priority 0. The platform restricts the short Home broadcasts to privileged
receivers. This launcher can act only after the operating system starts handing
control to Amazon Home. It watches the same foreground usage events as dumbtv.
Usage access can disclose the apps you open to the launcher. Processing is local.

The worker remembers a handle to its own live task so it can bring that task
forward with fewer Android system calls. It briefly checks more often as the grid
pauses and recognises separate Home presses within the old debounce window.
It checks every 250 ms on the grid, every 65 ms in other apps and every second
with the screen off. Checking more often in other apps can cost CPU time.
The exact activity check and the intentional Amazon Home pause remain in place.

## Build locally

Use Bash, Python 3, JDK 21, Android SDK platform 36, SDK build tools 36.1.0,
OpenSSL, zip and shasum. Set JAVA_HOME and ANDROID_HOME. From this directory,
choose a private output path outside any Git repository. Keep the signing key
and password file private. Android requires the same key for updates.

```sh
git clone --depth 1 --branch launcher-v1.13 https://github.com/humblemuzzu/dumbtv.git /path/to/dumbtv
./build.sh /path/to/dumbtv /private/path/quick-home
```

The build extracts the pinned Git commit and ignores local edits to that clone.
Inspect the printed signature, SDK level, package and permissions before
installation. Expect PACKAGE_USAGE_STATS, RECEIVE_BOOT_COMPLETED, REORDER_TASKS,
READ_LOGS and SYSTEM_ALERT_WINDOW. The last two are optional for the user and
declared only up to API 25. No compiled Quick Home APK or signing key is published here.

## Test on a clean unit

Keep Amazon Home installed and enabled. Skip this procedure if another Home
redirect is running. Set ANDROID_SERIAL to the authorised device. Check the model
and build first. Do not install over an existing Quick Home package.

```sh
adb shell getprop ro.product.model
adb shell getprop ro.build.version.incremental
adb shell pm list packages -u tv.dumbtv.quickhome
adb install /private/path/quick-home/quick-home.apk
adb shell appops set tv.dumbtv.quickhome GET_USAGE_STATS allow
adb shell am start -n tv.dumbtv.quickhome/.Home
```

Use the grid's Options to configure apps and appearance. To measure the handoff
from an idle dumbtv or Quick Home grid, run the following command. It sends
five short Home presses and reads only matching launcher events.

```sh
./measure.sh | python3 summary.py
```

The reported interval starts when Amazon Home gains focus and ends when the
grid regains focus. A launch event is only a proxy for rendering. These numbers
cannot establish which frames were visible on the TV. Check the physical
remote from inside an app, long Home and the fallback separately.

## Optional dark transition in 1.13-q4

The basic configuration above uses usage access only. Two additional permissions
are available on the tested build. Both have broad scope. Review the source
and verify the installed APK before granting them.

- READ_LOGS lets an app read device logs. This build runs a fixed logcat command
  filtered to the events buffer, the activity focus tag and the owner profile's
  exact Amazon Home component. It processes those events locally without saving
  log lines. It emits timing and transition status messages.
- SYSTEM_ALERT_WINDOW permits drawing over other apps. Quick Home uses it for a
  solid, non-interactive dark window while its grid returns. It schedules removal
  on grid focus or animation completion and has a 900 ms fallback timer.
  Neither option can hide every frame, especially during boot or a system stall.

To opt into both on this build, restart the launcher after granting them.

```sh
adb shell am force-stop tv.dumbtv.quickhome
adb shell pm grant tv.dumbtv.quickhome android.permission.READ_LOGS
adb shell appops set tv.dumbtv.quickhome SYSTEM_ALERT_WINDOW allow
adb shell am start -n tv.dumbtv.quickhome/.Home
```

To undo both on a fresh installation and keep the grid, run the following.
If returning to stock after using these features, undo both first.

```sh
adb shell am force-stop tv.dumbtv.quickhome
adb shell appops set tv.dumbtv.quickhome SYSTEM_ALERT_WINDOW default
adb shell pm revoke tv.dumbtv.quickhome android.permission.READ_LOGS
adb shell am start -n tv.dumbtv.quickhome/.Home
```

## Back to stock Home

Use Options → Open Amazon's home screen for a temporary visit. For a clean unit
with Quick Home as the only redirect, these commands stop it and preserve its
data. Re-enable it with pm default-state before reactivating it.

```sh
adb shell am force-stop tv.dumbtv.quickhome
adb shell appops set tv.dumbtv.quickhome GET_USAGE_STATS default
adb shell pm disable-user --user 0 tv.dumbtv.quickhome
adb shell am start -a android.intent.action.MAIN -c android.intent.category.HOME
```

## Earlier 1.13-q3 test limits

In one five-press run from a warm grid, median focus time fell from 262 ms
on upstream 1.13 to 62 ms on this build. The ranges were 90–422 ms and
44–287 ms respectively. A separate interrupted run right after installation
had a 983 ms outlier. The sample is small and the measured interval excludes
the time to draw the grid. A stock Home flash is still possible.
