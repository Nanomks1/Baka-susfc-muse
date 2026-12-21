# BakaSU kernel zip builder — Realme 9 Pro 5G (oscar)

This repository builds a flashable **BakaSU root kernel zip** for the
Realme 9 Pro 5G (codename **oscar**, models RMX3471 / RMX3472) running
**LineageOS 24.0** (Android 17).

You flash the zip in OrangeFox after every LineageOS update to get root
back. The zip only replaces the kernel inside the **boot** partition.
It never touches **vendor_boot** (where recovery lives on this phone),
so OrangeFox stays safe. Apps, data, root settings and modules are not
erased by an OTA or by this zip.

No coding needed: GitHub Actions does the building. You tap
**Run workflow**, wait, and download the zip.

> **Warning:** this is for oscar on LineageOS 24.0 only. Never flash a
> generic GKI KernelSU/BakaSU zip on this phone — its kernel is
> 5.4 non-GKI and needs this device-specific build. Never relock the
> bootloader with a custom ROM; that bricks the phone. The boot warning
> at startup is Realme's unlocked-bootloader warning; root and hiding
> modules cannot remove it.

---

## How the matching works (the important idea)

A kernel zip only works if it matches the LineageOS build on the
phone. LineageOS stamps its kernel with the exact source commit it
was built from (for example `5.4.302-qgki-g22bfaae83596`), and the
phone's vendor modules refuse to load if the kernel's version string
differs by even one character — dead Wi-Fi and camera are the usual
symptom of a mismatch.

So this builder does **not** build the newest kernel code. It asks
LineageOS which exact kernel commit its **latest released oscar
build** shipped (from the official build manifest at
download.lineageos.org) and builds precisely that commit, with the
version string pinned to match. If you install an older LineageOS
build than the latest, use the workflow's exact-commit box instead
of leaving it empty.

## The three updates, and who handles each

| Update | How | Who |
|---|---|---|
| **LineageOS** (weekly) | Leave all boxes empty, run workflow, flash zip after the OTA | You, alone |
| **BakaSU** (occasional) | Paste the commit ID of a **stable release** into the BakaSU version box, rebuild, flash, then update the manager app to match | You, after checking the release is stable |
| **SUSFS** (rare) | The SUSFS patch is a file in this repo (`patches/susfs-5.4.patch`). Updating it means replacing that patch with a newer 5.4 backport and test-building | Maintainer work — not a workflow box |

BakaSU is pinned on purpose. "Latest" BakaSU code is untested and
forces a manager update every time; a stable release is the right
moment to move. Kernel and manager must always be the **same BakaSU
version** — update the kernel first, reboot, then update the manager,
never the other way round.

SUSFS is updated only for a real reason (a hiding module requires a
newer SUSFS, BakaSU drops the old one, or a relevant bug fix), not
just because a new version exists.

---

## 1. Put this on GitHub (one time only)

1. Go to [github.com](https://github.com) and sign in.
2. **+** (top right) → **New repository**. Name it e.g.
   `oscar-bakasu-builder`. **Public** gives unlimited free Actions
   minutes; private also works. Create it.
3. Upload everything in this project, including the `.github`
   folder, and commit.

## 2. Build a kernel zip

1. Repository → **Actions** tab → **Build BakaSU kernel zip**.
2. **Run workflow**. The boxes:
   - **BakaSU version (commit ID):** empty = the pinned, proven
     version. Paste a stable release's commit ID only when updating
     BakaSU (section 5).
   - **LineageOS kernel branch:** `lineage-24.0`, leave it.
   - **Exact kernel commit ID:** empty = auto-detect from the latest
     LineageOS build (normal). Fill only for an older ROM build.
   - **SUSFS tick box:** unticked = plain BakaSU (proven default).
     Ticked = BakaSU + SUSFS hiding layer; zip name contains
     `SUSFS` so they cannot be confused.
3. Wait roughly 25–40 minutes. Green check = success. Red X =
   failure; open the run and read/screenshot the failed step.
4. Open the finished run → **Artifacts** → download. GitHub wraps
   the download in another zip; unzip once to get the flashable zip
   plus a `.sha256` file. The run summary shows the zip name,
   SHA256, kernel commit and BakaSU version — check the SHA256
   matches before flashing.

A build also runs automatically **every Tuesday** (after the weekly
LineageOS release). The automatic build is always the plain build.

## 3. Install the matching BakaSU manager

Kernel and manager must be the same BakaSU version; the build
summary shows the version number (for example `35309`, or `35341`
for BakaSU v1.0.0). Get the manager from the official project,
<https://github.com/Baka-SU/BakaSU> (Releases), or tap the update
banner inside the manager **after** flashing the new kernel and
rebooting. Uninstalling the manager does not remove root.

## 4. Flashing after a LineageOS update (the routine)

Prepare the zip **before** updating, never after.

1. Run the builder (section 2) so a zip matching the new LineageOS
   build is on the phone. Keep the previous proven zip too.
2. Back up important data off the phone. In OrangeFox, back up the
   **Boot** partition — that backup is your way back.
3. Flash the LineageOS update in OrangeFox, with
   "reflash OrangeFox after update" ticked if your OrangeFox offers
   it (an OTA otherwise replaces OrangeFox with LineageOS recovery
   on the new slot).
4. Reboot to recovery (new slot), flash the BakaSU zip. Do not tick
   any wipe, dm-verity or encryption options.
5. Reboot to system. Manager should say **Working**. Check the
   basics: Wi-Fi, mobile data, camera, fingerprint, charging,
   sound, and any services you depend on.
6. Refresh your rescue kit (section 6) with the stock images from
   the new build.

See `UPDATE-ROUTINE.md` for the full checklist version.

## 5. Updating BakaSU itself

1. Open <https://github.com/Baka-SU/BakaSU/releases>. Take the
   newest **stable** release, never a beta/pre-release.
2. On the release page, tap the short commit ID next to the tag and
   copy the full commit ID from the commit page.
3. Actions → Run workflow → paste it into **BakaSU version**, tick
   SUSFS if that is your daily build → Run.
4. Download the zip, back up Boot in OrangeFox, flash, reboot.
5. Then update the manager to the matching version (update banner
   in the app, or the release APK).
6. Keep the previous zip + manager as fallback for about a week.
   If the build fails with a new BakaSU, the integration patches in
   `patches/` may need adjusting — that is maintainer work.

## 6. Rescue kit and recovery

Keep copies on the phone **and** a computer:

- Proven plain zip, and the SUSFS zip once it has proven itself
- Matching manager APK
- `OrangeFox-R12.0-Unofficial-oscar.img` (or your recovery image)
- Stock `boot.img`, `dtbo.img`, `vbmeta.img`, `vendor_boot.img`
  from the exact installed LineageOS build
- Any module zips you rely on (for example BRENE)

If the phone bootloops or hardware stops working after a flash:
OrangeFox → restore the Boot backup, or reflash the previous proven
zip. Data is not touched by any of this. If OrangeFox is gone
(LineageOS recovery instead), flash the stock `boot.img` from your
exact build with fastboot from a computer, then reinstall recovery.

## 7. Hiding layers (optional, honest limits)

SUSFS hides kernel/root traces; a module such as BRENE additionally
hides ROM traces, mounts and properties; hiding the installed-app
list is a separate layer (HMA-OSS, which needs a Zygisk module
first). Add one layer at a time, only after the basics pass, and
turn off the manager's built-in SUSFS toggles when BRENE manages
SUSFS so they do not conflict.

The ceiling: an unlocked bootloader and hardware attestation cannot
truly be hidden, and strong Play Integrity will not pass on every
custom ROM/services setup no matter what is stacked. Optimise for a
real app that refuses to work, not for a detector app's score —
detectors are stricter than real apps.

---

## What is in this repository

| File | What it does |
|---|---|
| `build.sh` | The whole build: resolves the exact LineageOS kernel commit, downloads sources + compiler, adds BakaSU (and SUSFS if requested), compiles, packages the AnyKernel3 zip. Pinned versions at the top. |
| `.github/workflows/build.yml` | GitHub Actions workflow: inputs, Tuesday schedule, artifact + summary upload. |
| `patches/bakasu-manual-hooks.patch` | Kernel hooks BakaSU needs on this non-GKI kernel (plain build). |
| `patches/susfs-5.4.patch` | SUSFS v2.4.0 kernel-side patch, backported for 5.4 (SUSFS build only). |
| `patches/bakasu-susfs-inline-hooks.patch` | Hooks connecting BakaSU to SUSFS (SUSFS build only). |
| `config/bakasu.config` | Enables BakaSU, manual hooks, no SUSFS. |
| `config/bakasu-susfs.config` | Enables BakaSU + SUSFS (SUSFS build only). |
| `anykernel/anykernel.sh` | Installer inside the zip. Asserts device `oscar`, writes `boot` only, slot-aware, preserves ramdisk/DTB. |
| `UPDATE-ROUTINE.md` | One-page update/rescue checklist. |

## Sources and credits

Everything this project is built from, nothing hidden:

**Downloaded and built by `build.sh`:**

- Kernel: [LineageOS android_kernel_realme_sm6375](https://github.com/LineageOS/android_kernel_realme_sm6375),
  branch `lineage-24.0`. Exact commit auto-detected from the latest
  build's manifest via the official LineageOS API
  (download.lineageos.org).
- Kernel configuration: `vendor/holi-qgki_defconfig` +
  `vendor/debugfs.config`, as specified by LineageOS
  [android_device_realme_sm6375-common](https://github.com/LineageOS/android_device_realme_sm6375-common)
  (BoardConfigCommon.mk). The device tree
  [android_device_realme_oscar](https://github.com/LineageOS/android_device_realme_oscar)
  is where the partition layout (boot / dtbo / vendor_boot, A/B
  slots, recovery in vendor_boot) was verified.
- Root: [BakaSU](https://github.com/Baka-SU/BakaSU) by the Baka-SU
  team, pinned commit in `build.sh` (35309 as shipped; v1.0.0 =
  35341 = `5a0e8dd6cbfe62690d8060a3c3e98d35fe686eac`). BakaSU is a
  fork of [KernelSU](https://github.com/tiann/KernelSU) by tiann;
  the manual-hook integration follows KernelSU's non-GKI guide.
- SUSFS: [SUSFS](https://gitlab.com/simonpunk/susfs4ksu) by
  simonpunk, v2.4.0, via the
  [NonGKI_Kernel_Build_2nd](https://github.com/JackA1ltman/NonGKI_Kernel_Build_2nd)
  backport by JackA1ltman — the same project BakaSU's own release
  notes recommend for non-GKI kernels. (Upstream SUSFS 5.4
  branches are too old to use directly.)
- Installer: [AnyKernel3](https://github.com/osm0sis/AnyKernel3)
  by osm0sis, pinned commit in `build.sh`.
- Compiler: AOSP prebuilt clang r596125 from
  [android.googlesource.com](https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86),
  the same toolchain LineageOS 24 itself uses.
- Build machine: GitHub Actions (ubuntu-24.04 runner) with
  actions/checkout, actions/cache and actions/upload-artifact.

**Used on the phone, not part of the build:**

- [LineageOS 24.0](https://download.lineageos.org/devices/oscar/builds)
  for oscar — the ROM this kernel matches.
- OrangeFox recovery (R12.0 unofficial oscar build) — flashes the
  zip and holds the boot backup.
- Optional hiding module: [BRENE](https://github.com/rrr333nnn333/BRENE)
  by rrr333nnn333 (v0.0.78 supports SUSFS 2.4.0).
- Optional app-list hiding: HMA-OSS plus a Zygisk module, only if
  a real app requires that layer.

This project only packages other people's open-source work for one
device. Kernel, BakaSU, SUSFS and AnyKernel3 remain under their own
licenses (GPL-2.0 for the kernel and BakaSU kernel code). If you
fork this for another device, change the device assert, defconfig,
kernel source and patches — do not just rename it.

## Status

Proven on RMX3471, LineageOS 24.0 build 20261214
(kernel `5.4.302-qgki-g22bfaae83596`): plain BakaSU 35309 and the
SUSFS v2.4.0 test build both boot and work. Anything newer than
that is a test build until it has passed the basics on the phone —
keep the proven zip as fallback.
