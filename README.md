# BakaSU kernel zip builder — Realme 9 Pro 5G (oscar)

This repository builds a flashable **BakaSU root kernel zip** for the
Realme 9 Pro 5G (codename **oscar**, models RMX3471 / RMX3472) running
**LineageOS 24.0**.

You flash the zip in OrangeFox after every LineageOS update to get root
back. The zip only replaces the kernel inside the **boot** partition.
It never touches **vendor_boot** (your recovery), so OrangeFox stays safe.

You do not need to know how to code. GitHub does the building for you,
the same way your app builds work.

---

## 1. Put this on GitHub (one time only)

1. Go to [github.com](https://github.com) and sign in.
2. Click the **+** at the top right → **New repository**.
3. Name it something like `oscar-bakasu-builder`. Choose **Private**
   or **Public** — both work. Click **Create repository**.
4. On the new empty repo page, click **uploading an existing file**.
5. Unzip the builder zip you were given on your computer, then drag
   **everything inside it** (including the `.github` folder) into the
   upload box. Wait for the upload to finish, then click
   **Commit changes**.

> If the `.github` folder does not upload by dragging (some computers
> hide folders starting with a dot), tell Muse — there is a simple fix.

## 2. Build a kernel zip

1. Open your repository on GitHub and click the **Actions** tab.
2. If GitHub asks, click the green button to enable workflows.
3. Click **Build BakaSU kernel zip** on the left.
4. Click **Run workflow** (right side), leave the boxes as they are,
   and click the green **Run workflow** button.
5. Wait. The build takes a while (downloading sources + compiling).
   A green check mark means it worked. A red X means it failed —
   screenshot it and send it to Muse, do not try to fix code yourself.
6. Click the finished run. At the bottom, under **Artifacts**, download
   the file named like
   `BakaSU-oscar-LOS24-5.4.302-20261216-ksu35309.zip`.
   Note: GitHub wraps downloads in another zip. Unzip it once to get
   the real flashable zip inside, plus a `.sha256` text file.
7. The run page also shows a summary with the zip name, its SHA256
   fingerprint, and the BakaSU version. The fingerprint lets you check
   the file was not damaged: it must match the `.sha256` file.

A fresh build also runs automatically every Tuesday (after the weekly LineageOS build), so there is
usually a recent zip waiting for you in the Actions tab. The weekly
automatic build is always the normal plain build (no SUSFS).

### Plain or SUSFS build?

When you click **Run workflow** there is a tick box called
**SUSFS hiding layer (test build)**:

- **Unticked (normal):** plain BakaSU root. This is the proven
  build you already use. The zip is named `BakaSU-oscar-...`.
- **Ticked (test):** BakaSU plus SUSFS, an extra layer that hides
  root traces from apps that look for them. The zip is named
  `BakaSU-SUSFS-oscar-...` so you can tell them apart.

Only flash a SUSFS zip when Muse tells you to test it, and keep
your plain zip and your OrangeFox boot backup as the way back.
The manager app version is the same for both builds. SUSFS
settings live inside the BakaSU manager app after flashing.

## 3. Install the matching BakaSU manager app

The kernel and the manager app must be the **same BakaSU version**.
The build summary tells you the version number (for example `35309`).

- Get the manager from the official BakaSU project:
  <https://github.com/Baka-SU/BakaSU> — either the latest **Release**,
  or the newest CI build from the "Latest CI build" (nightly.link)
  badge in its README.
- Install the APK like any normal app. If Android asks, allow
  installing from your browser/files app.
- After flashing the kernel zip and rebooting, open the manager.
  It should say BakaSU is working/installed. If it says the version
  does not match, you have the wrong manager version — tell Muse
  the numbers it shows.

## 4. Flashing after a LineageOS update (the routine)

Every LineageOS OTA update replaces the kernel, so root disappears
until you flash this zip again. Your apps, data, root settings and
modules are **not** erased — they come back when root returns.

1. **Before updating:** make sure you have a recent kernel zip from
   GitHub (step 2) on your phone, and that your important data is
   backed up. In OrangeFox, back up the **boot** partition
   (Backup → tick Boot → swipe). This backup is your way back.
2. Install the LineageOS update. Note: the update also replaces
   OrangeFox with LineageOS recovery on the new slot. If your
   OrangeFox offers "reflash OrangeFox after update" (or similar),
   use it. Otherwise ask Muse — there is a routine for this.
3. Reboot into OrangeFox recovery.
4. Tap **Install**, choose the BakaSU zip, swipe to flash.
   Do **not** tick any wipe, dm-verity, or encryption options.
5. Reboot to system. Open the BakaSU manager and check root works.
6. Quick check: Wi-Fi, mobile data, camera, fingerprint, charging.

**Rebuild the zip about once a month**, and always rebuild if
LineageOS changes the kernel version. Do not flash a months-old zip
over a brand-new update — it would put an old kernel back.

> **Important matching rule:** the zip only works with LineageOS
> builds whose kernel is from the same source commit. The build
> summary shows that commit. If an update changes the kernel and
> Wi-Fi/camera stop working after flashing an older zip, that is
> this mismatch: restore your boot backup, run a fresh build on
> GitHub, and flash the new zip instead.

## 5. Updating BakaSU itself (later, optional)

When you want a newer BakaSU:

1. Go to <https://github.com/Baka-SU/BakaSU>, click the latest commit
   at the top of the file list, and copy its full commit ID
   (a long string of letters and numbers).
2. In your builder repo: Actions → Build BakaSU kernel zip →
   Run workflow → paste the commit ID into the **BakaSU version** box
   → Run workflow.
3. Download the new zip **and** the matching new manager app
   (the build summary shows the new version number).
4. If the build fails with a new BakaSU version, the integration
   patch may need updating. Screenshot the failure for Muse —
   that is expected maintenance, not something you broke.

## 6. If something goes wrong (rescue)

- **Phone bootloops or will not start after flashing the zip:**
  Hold Power + Volume Up to enter OrangeFox. Restore your **boot**
  backup (Restore → your backup → tick Boot → swipe), then reboot.
  The phone returns to exactly how it was before the zip.
- **No OrangeFox (LineageOS recovery instead):** connect the phone
  to your work computer and ask Muse to walk you through flashing
  the stock `boot.img` from your exact LineageOS build with fastboot.
  Keep that stock boot image somewhere safe if Muse gives you one.
- **Root missing but phone works:** you probably just need to flash
  the zip again (step 4), or the manager app version does not match
  (step 3).
- Never flash a generic "GKI" KernelSU/BakaSU zip from the internet.
  This phone needs this device-specific zip only.

## What is in this repository (for reference)

| File | What it does |
|---|---|
| `build.sh` | The whole build: downloads sources + compiler, adds BakaSU, compiles, makes the zip. Pinned versions are at the top. |
| `.github/workflows/build.yml` | Tells GitHub Actions to run `build.sh` and upload the zip. |
| `patches/bakasu-manual-hooks.patch` | The small kernel changes BakaSU needs on this phone (plain build). |
| `patches/susfs-5.4.patch` | SUSFS v2.4.0 kernel-side patch for this 5.4 kernel (SUSFS build only). |
| `patches/bakasu-susfs-inline-hooks.patch` | Hooks connecting BakaSU to SUSFS (SUSFS build only). |
| `config/bakasu.config` | Turns BakaSU on (manual hooks, no SUSFS). |
| `config/bakasu-susfs.config` | Turns BakaSU + SUSFS on (SUSFS build only). |
| `anykernel/anykernel.sh` | Installer script inside the flashable zip. Device check: oscar. Writes boot only. |

Kernel source: LineageOS `android_kernel_realme_sm6375`, branch
`lineage-24.0`, config `vendor/holi-qgki_defconfig` +
`vendor/debugfs.config`, compiled with the same clang LineageOS 24
uses (r596125). BakaSU: plain manual hooks by default; optional
SUSFS v2.4.0 inline-hook test build via the workflow tick box.
