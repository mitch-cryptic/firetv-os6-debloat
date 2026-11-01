# Bundled APKs

These are included **unmodified** for convenience because the maintainers found the usual
sources unreliable on Android 7 (SDK 25). Verify them yourself before installing.

| File | Package | Version | SHA-256 |
|---|---|---|---|
| `projectivy-4.68.apk` | `com.spocky.projengmenu` | 4.68 | `8ab221001b3e334dcb47ab6993637696a916143a227d811274b02a2402afb2e0` |
| `lm-mini-v2.apk` | `com.wolf.minilm` | 2 (`versionCode=2`) | `8b0ff48ca1b3003afa79094cdb2013e690bfbae1fcb16b7c700e7651665c8117` |

Check:

```bash
cd apks && shasum -a 256 -c SHA256SUMS.txt
```

## Provenance

**projectivy-4.68.apk** — Projectivy Launcher by Despesse Mickael (Spocky). Fetched from the
Aptoide CDN mirror. Signing certificate:

```text
Owner: CN=Despesse Mickael, OU=Unknown, O=Unknown, L=Villeurbanne, ST=Unknown, C=FR
SHA256: F6:69:7B:F4:08:2E:E9:75:11:E4:DE:07:86:31:93:88:4A:01:5B:7A:B5:86:04:30:32:1B:DA:10:42:B0:AA:DD
```

Verify with:

```bash
keytool -printcert -jarfile apks/projectivy-4.68.apk
```

> Note: the Aurora Store build fails on SDK 25 with *"There was a problem parsing the package"*
> because it ships as a split bundle. The single APK installs fine over ADB.

**lm-mini-v2.apk** — Launcher Manager Mini V2 by SweenWolf, originally distributed via
[AFTVnews](https://www.aftvnews.com/fire-tv-home-screen-replacement-is-possible-again-with-new-launcher-manager-mini-release/)
and the XDA thread. This copy was downloaded on-device with the Downloader app (code `8112414`).
Signing certificate:

```text
Owner: CN=bad.wolf.com, OU=App Hacking, O=Animators, L=Monrovia, ST=California, C=US
SHA256: EA:12:70:01:5D:DB:C0:6F:D3:B5:7B:06:B1:23:C8:C8:28:ED:5F:76:19:36:11:A1:8E:8B:D1:FA:70:37:81:9B
```

The same certificate signs LM Mini v1, so v2 is the same developer. The APK declares
`RECEIVE_BOOT_COMPLETED`, `READ_LOGS`, `SYSTEM_ALERT_WINDOW`, `PACKAGE_USAGE_STATS`,
`QUERY_ALL_PACKAGES` and `INTERNET`; the only URLs in the dex are `localhost`.

## Legal

These files are **not** covered by this repository's MIT license. They remain the property of
their respective authors. They are redistributed unmodified with hashes purely so that users on
Android 7.1 can reproduce the setup. No affiliation, endorsement, or warranty is implied.

If you are a rightsholder and want a file removed, open an issue and it will be deleted.
