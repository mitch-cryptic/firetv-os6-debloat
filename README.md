# Fire TV OS 6 — Debloat + Custom Launcher (AFTMM / mantis)

## Optional Quick Home experiment for Fire OS 6

[Quick Home](quick-home/) is a separate launcher build for the 2018 Stick 4K on NS6711.
It aims to shorten the Amazon Home flash. It cannot take ownership of the Home key.
It uses no APKs or debloat scripts from the original project. The Projectivy setup
below is a separate alternative. Use one Home redirect at a time.

> ## ⚠️ Read this first
>
> **This repo is vibecoded.** It was assembled by an AI agent driving ADB at a real TV, patched
> together from community knowledge, trial and error, and a lot of `dumpsys`. It works on the one
> device it was tested on. It may not work on yours.
>
> **Nobody here is responsible for what happens to your device.** No warranty, no support, no
> guarantees. If you brick your Fire TV, that's on you. Everything here is reversible *if* ADB
> still works. If you can't get ADB back, your recovery path is a factory reset.
>
> Scripts are provided as-is. Read them before running them. They are short.

Tested on:

| | |
|---|---|
| Device | Fire TV Stick 4K (1st gen, 2018) |
| Model | `AFTMM` / codename `mantis` |
| Fire OS | **6.7.1.1** (`NS6711/5908`) |
| Android | 7.1.2 / **SDK 25** |
| ADB | Wireless debugging, non-root shell |

Other Fire OS 6 devices will probably behave similarly. Fire OS 7/8 will not — they differ
in both the protected-package list and the launcher plumbing.

---

## What this actually does

1. **Replaces the visible home screen** with [Projectivy Launcher](https://github.com/Spocky/Projectivy-Launcher)
   by way of [Launcher Manager Mini v2](https://www.aftvnews.com/fire-tv-home-screen-replacement-is-possible-again-with-new-launcher-manager-mini-release/).
2. **Disables 28 packages** — Amazon ads, ad bidding, telemetry, Amazon Music, Amazon Photos,
   IMDB, Silk, screensavers, the system Downloads app, ZEE5, and friends.
3. **Provides a one-command restore** for everything it disables.

## What this can **not** do on Fire OS 6.7.1.1

These are firmware walls, not bugs in the guide. Verified on the test device:

```text
pm disable-user --user 0 com.amazon.tv.launcher
→ java.lang.SecurityException: Cannot disable a protected package: com.amazon.tv.launcher

cmd package set-home-activity com.spocky.projengmenu/...
→ Success        # and then Fire OS ignores it anyway

pm disable-user --user 0 com.amazon.device.software.ota
→ Cannot disable a protected package
```

So: **the Amazon launcher stays installed and enabled.** There is no true system-level home
replacement on this build. The redirect approach is the only route, and it costs you a short
flash of Amazon's UI on each Home press (see [Known behaviour](#known-behaviour)).

Protected on this build (everything here fails with `SecurityException`):

```text
com.amazon.tv.launcher
com.amazon.device.software.ota
com.amazon.device.software.ota.override
com.amazon.venezia            # Amazon App Store
com.amazon.adep
com.amazon.ftvads.deeplinking
com.amazon.client.metrics
com.amazon.device.metrics
com.amazon.minerva.client.api
com.amazon.device.logmanager
com.amazon.device.crashmanager
com.amazon.diode
com.fireos.usagestats.proxy
com.amazon.tv.csapp
com.amazon.tv.oobe
com.amazon.tcomm
com.amazon.securitysyncclient
com.amazon.whisperlink.core.android
```

---

## Quick start

```bash
adb connect <TV_IP>:5555
adb devices            # must say "device"

bash scripts/setup-launcher-manager.sh    # grants + starts services
# ... do the 4 UI steps in Step 3 below ...

bash scripts/debloat.sh --dry-run         # look first
bash scripts/debloat.sh                   # then apply
```

Restore anything at any time:

```bash
bash scripts/restore.sh
```

---

## Step 1 — Enable ADB

Settings → My Fire TV → About → click **Fire TV Stick** 7 times → Developer Options →
**ADB Debugging: ON**. Then `adb connect <TV_IP>:5555` and accept the prompt on the TV.

## Step 2 — Install Projectivy Launcher

```bash
adb install -r apks/projectivy-4.68.apk
```

Useful if you'd rather verify the APK yourself first:

```bash
keytool -printcert -jarfile apks/projectivy-4.68.apk | grep -E "Owner|SHA256"
# Owner: CN=Despesse Mickael   (Spocky's real signing cert)
```

> Aurora Store served a **split bundle that fails with "There was a problem parsing the package"**
> on SDK 25. Install the single APK over ADB instead — that's why it's bundled here.

## Step 3 — Install + configure Launcher Manager Mini v2

```bash
adb install -r apks/lm-mini-v2.apk
bash scripts/setup-launcher-manager.sh
```

Then finish it on the TV (D-pad; touch taps do not activate these cards):

1. Open **Launcher Manager (Mini V2)**.
2. **Custom launcher** → OK → pick **Projectivy Launcher**.
3. **Enable/Disable Custom Launcher** → OK. Status flips to **Active**.
4. **OTHER OPTIONS** → **Launch on Boot** → OK (on).
5. If **TOKEN** says `NO_TOKEN` → **Generate Token**.

Verify from the shell:

```bash
bash scripts/verify.sh
```

Expected: `Custom Launcher Status : Active`, `LogcatService` and `DreamListenerService` both
running, Home landing on `com.spocky.projengmenu`.

## Step 4 — Debloat

```bash
bash scripts/debloat.sh --dry-run    # prints what it would disable
bash scripts/debloat.sh              # applies, reports protected ones
```

The package list lives in [`packages.txt`](packages.txt) with categories. Edit it if you want a
smaller or larger cut. Anything protected is skipped and reported, not treated as fatal.

> **`com.amazon.tigris`** (Amazon Appstore client) is in the list. If you buy apps through the
> Amazon Appstore, or an app's licensing breaks, re-enable it:
> `adb shell pm enable --user 0 com.amazon.tigris`

## Step 5 — Restore

```bash
bash scripts/restore.sh
```

Re-enables every package in `packages.txt` and resets the OTA background-run appop. Doesn't
touch anything you disabled yourself.

---

## Known behaviour

| Symptom | Why |
|---|---|
| ~3 s of Amazon's home screen before Projectivy appears | Fire OS holds back app launches after a Home press. Compensated for, not eliminated. |
| First Home press after a reboot is slower | Services are still warming up. |
| Home returns to Amazon after a firmware update | Expected. Updates re-enable packages and reset appops. Re-run Steps 3–4. |
| `set-home-activity` says Success but nothing changes | Fire OS ignores it. Documented above. |

Boot persistence **works with v2** — both services come up automatically and Projectivy is front
after a cold boot. That was the specific defect v1 had.

---

## DNS / ad blocking

Android 7.1.2 has **no Private DNS** (that's Android 9+), and without root you cannot edit
`/etc/hosts` or `iptables`. There is no "shell-level blocklist" option. Honest answer.

Two things that do work:

1. **Static DNS on the TV** — Settings → Network → Wi-Fi → your network → Advanced →
   IP settings: Static → DNS 1 `94.140.14.14`, DNS 2 `94.140.15.15` ([AdGuard DNS](https://adguard-dns.io/)).
2. **Router-level block** — same DNS, applied network-wide. This is also the **only** way to block
   Amazon's OTA hosts, since the OTA packages themselves are protected and cannot be disabled.

`scripts/debloat.sh` additionally sets `RUN_IN_BACKGROUND=ignore` on the two OTA packages as a
best-effort mitigation. It is not a guarantee: `force-stop` on them is also blocked.

---

## Legal / provenance

Not affiliated with Amazon, Projectivy, or Launcher Manager. Trademarks belong to their owners.

The APKs in [`apks/`](apks/) are redistributed **unmodified**, for convenience, with SHA-256
hashes in [`apks/SHA256SUMS.txt`](apks/SHA256SUMS.txt). They are the property of their
respective authors — Projectivy (Despesse Mickael) and Launcher Manager Mini (SweenWolf).
If you are a rightsholder and want a file removed, open an issue and it will be deleted.

The scripts and docs are MIT licensed. The APKs are **not** covered by that license.

---

## Files

```text
apks/                 bundled APKs + hashes + provenance
packages.txt          the debloat list, grouped by category
scripts/debloat.sh    disable + report protected
scripts/restore.sh    re-enable everything
scripts/verify.sh     check launcher-manager state + Home behaviour
scripts/setup-launcher-manager.sh   grants, appops, deviceidle, service start
```
