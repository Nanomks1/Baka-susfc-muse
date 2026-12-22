# BakaSU kernel zip builder — Realme 9 Pro 5G (oscar)

Builds a flashable **BakaSU root kernel zip** for the Realme 9 Pro 5G
(oscar, RMX3471/RMX3472) on **LineageOS 24.0** (Android 17). Flash it
after every LineageOS update to get root back. The zip replaces only
the kernel inside **boot** — never vendor_boot (recovery), dtbo, or
data. No coding needed: GitHub Actions builds, you tap **Run
workflow** and download.

> **Built with AI help.** Created by the owner (not a programmer)
> with an AI assistant (Muse, by Meta); the owner tested builds on
> a real RMX3471. AI-written code can still contain mistakes. A bad
> kernel zip can bootloop the phone or break Wi-Fi/camera. Keep the
> rescue kit, back up Boot before flashing, verify the summary
> table, and use entirely at your own risk.
>
> **oscar + LineageOS 24.0 only.** Never flash a generic GKI zip
> (this is a 5.4 non-GKI kernel), and never relock the bootloader
> with a custom ROM — that bricks the phone. The startup warning is
> Realme's unlocked-bootloader warning; nothing can remove it.

## Pinned versions

| Component | Version |
|---|---|
| BakaSU `pinned` (default) | 35309 — `963810b7a14406599ced98b8d64107921b01a951` |
| BakaSU `latest-stable` | auto-detected newest stable release |
| SUSFS | v2.4.0 (backport patch in `patches/`) |
| LineageOS kernel | auto-detected exact commit of latest oscar build |
| AnyKernel3 | `41f04bdb4ee30a44e429c2c1131d5e8bb32b15f1` |
| Compiler | clang r596125 (same as LineageOS 24) |

The kernel must match the installed LineageOS build exactly, or
vendor modules refuse to load (dead Wi-Fi/camera). So the builder
reads the latest build's manifest from download.lineageos.org and
builds that exact kernel commit — never the newest code. For an
older ROM build, fill the exact-commit box instead of leaving it
empty. Check the match before flashing: **Settings → About phone →
LineageOS version** date vs. the build summary. Don't trust the
manager's kernel string if SUSFS/BRENE uname spoofing is on.

Updates: **LineageOS** — rebuild (auto-detect) and reflash after
OTA. **BakaSU** — choose `latest-stable`, rebuild, flash, then
update the manager to match (kernel first, manager second, same
version always). **SUSFS** — maintainer patch work, only for a real
reason, not a workflow box.

## 1. Fork and build your own

1. **Fork** this repo, then in your fork: **Actions** tab →
   enable workflows (GitHub disables them in forks by default).
2. Read `build.sh` and `.github/workflows/build.yml`. They download
   only from the official sources credited below. No secrets
   needed; the workflow's write permission only publishes a
   Release in your own fork.
3. **Actions → Build BakaSU kernel zip → Run workflow:**
   - BakaSU version: `pinned` or `latest-stable`
   - Custom commit ID: optional override, normally empty
   - Kernel branch: `lineage-24.0`; exact commit: empty (auto)
   - Build type: `plain`, `susfs`, or `both`
   - Publish Release: ticked = permanent download page with the
     ready zip, SHA256, BUILD-INFO.txt and full version notes.
     Every build gets its own Release; untick for private tests.
4. Wait ~25–40 minutes. The run summary and release notes list the
   exact LineageOS build, kernel commit, BakaSU version + commit,
   SUSFS version and SHA256 inside the zip. Verify before flashing.

No automatic schedule: every build is a deliberate choice.

## 2. Flashing (three ways)

Prerequisites: unlocked bootloader, matching zip, data backed up,
rescue kit ready. Prepare the zip **before** a LineageOS update.

**A. Custom recovery (OrangeFox/TWRP) — tested on oscar.**
Back up Boot → install LineageOS update (tick "reflash recovery"
if offered) → reboot recovery → Install zip, no wipe/dm-verity
options → reboot, check Wi-Fi/data/camera/fingerprint.

**B. adb sideload, LineageOS recovery — untested on oscar.**
Recovery → Apply update → Apply from ADB →
`adb sideload BakaSU-....zip`. "Signature verification failed" is
expected for add-on zips; choose Continue only if filename and
SHA256 match the release notes. adb stopping at 47% can still mean
success — judge by the phone screen. Keep stock `boot.img` on the
computer as rescue (no Boot backup in this way).

**C. Kernel Flasher app — untested on oscar.**
Already rooted: flash the zip to the active slot from Android
([Kernel Flasher](https://github.com/capntrips/KernelFlasher)).
For an OTA, flash to the inactive slot before rebooting. Unsure
about slots? Use way A.

Manager: must match the kernel's BakaSU version. Get it from
[BakaSU Releases](https://github.com/Baka-SU/BakaSU/releases) or the
in-app update banner **after** flashing and rebooting. Note the
version number is computed: `30000 + commit count + 700`; the
manager's displayed driver version is ground truth.

## 3. Rescue kit

On phone **and** computer: proven zip(s), matching manager APK,
recovery image, stock `boot/dtbo/vbmeta/vendor_boot.img` from the
exact installed build, module zips you rely on.

Bootloop or broken hardware: restore Boot backup, or reflash the
proven zip. No custom recovery: `fastboot flash boot boot.img`
with the stock image. Fastboot flashes images, never this zip.
Checklist version: `UPDATE-ROUTINE.md`.

## 4. Hiding layers (optional)

SUSFS hides kernel/root traces; BRENE adds ROM-trace/property
hiding; app-list hiding needs HMA-OSS + a Zygisk module. One layer
at a time, basics first, manager SUSFS toggles off when BRENE
manages SUSFS. Ceiling: unlocked bootloader and hardware
attestation cannot be hidden; strong Play Integrity will not pass
on every setup. Optimise for a real app, not a detector score.

## Files

| File | Purpose |
|---|---|
| `build.sh` | Whole build: resolve versions, download, patch, compile, package, verify zip |
| `.github/workflows/build.yml` | Actions inputs, summary, Release publishing |
| `patches/` | BakaSU manual hooks; SUSFS v2.4.0 5.4 backport; SUSFS inline hooks |
| `config/` | Kernel config fragments (plain / SUSFS) |
| `anykernel/anykernel.sh` | Zip installer: oscar assert, Android 17, boot only |
| `UPDATE-ROUTINE.md` | Update/rescue checklist |

## Sources and credits

Built by `build.sh`: [LineageOS kernel](https://github.com/LineageOS/android_kernel_realme_sm6375)
(config from [sm6375-common](https://github.com/LineageOS/android_device_realme_sm6375-common),
layout verified in [device_oscar](https://github.com/LineageOS/android_device_realme_oscar)),
[BakaSU](https://github.com/Baka-SU/BakaSU) (fork of
[KernelSU](https://github.com/tiann/KernelSU)),
[SUSFS](https://gitlab.com/simonpunk/susfs4ksu) by simonpunk via
[NonGKI_Kernel_Build_2nd](https://github.com/JackA1ltman/NonGKI_Kernel_Build_2nd)
backport, [AnyKernel3](https://github.com/osm0sis/AnyKernel3) by
osm0sis, AOSP clang from android.googlesource.com, GitHub Actions.

On the phone: [LineageOS 24.0](https://download.lineageos.org/devices/oscar/builds),
OrangeFox/TWRP or stock recovery, optional
[Kernel Flasher](https://github.com/capntrips/KernelFlasher),
[BRENE](https://github.com/rrr333nnn333/BRENE), HMA-OSS + Zygisk.

Builder scripts/docs: GPL-3.0 (see `LICENSE`). Components keep
their own licenses (kernel GPL-2.0, BakaSU GPL-3.0, others
GPL-family). Forking for another device means changing assert,
defconfig, kernel source and patches — not just renaming.

## Tested builds

Tested by the owner on a real phone (RMX3471): the release build
boots and works well.

| Date | LineageOS | BakaSU | SUSFS | Method | Result |
|---|---|---|---|---|---|
| 2026-12-22 | 24.0 | latest-stable | yes | custom recovery | Boots, works well |
| 2026-12-16 | 24.0-20261214 | 35309 | v2.4.0 | OrangeFox | Boots, basics OK |
| 2026-12-16 | 24.0-20261214 | 35309 | off | OrangeFox | Boots, root working |

Anything else is a test build until proven on a phone.
