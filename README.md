# BakaSU kernel zip builder — Realme 9 Pro 5G (oscar)

This repository builds a flashable **BakaSU root kernel zip** for the
Realme 9 Pro 5G (codename **oscar**, models RMX3471 / RMX3472) running
**LineageOS 24.0** (Android 17).

You flash the zip after every LineageOS update to get root back —
from a custom recovery, by `adb sideload`, or from Android with a
kernel flasher app (section 4). The zip only replaces the kernel inside the **boot** partition.
It never touches **vendor_boot** (where recovery lives on this phone),
so your recovery stays safe. Apps, data, root settings and modules are not
erased by an OTA or by this zip.

No coding needed: GitHub Actions does the building. You tap
**Run workflow**, wait, and download the zip.

> **Built with AI help — read this first.** This project was
> created with the help of an AI assistant (Muse, by Meta),
> working with the repo owner, who is not a programmer. The AI
> wrote the builder script, patches integration and documentation;
> the owner tested every build on a real RMX3471 and approved each
> step. That testing is real, but AI-written code can contain
> mistakes that neither of us caught. Understand the risk before
> using it: a bad kernel zip can bootloop your phone, break
> Wi-Fi/camera/fingerprint, or — in the worst case with a wrong
> file — leave it needing computer rescue. Always keep the rescue
> kit (section 6), back up Boot before flashing, and
> never flash a zip you cannot verify against its summary table.
> You use this entirely at your own risk; nobody guarantees it
> works on your phone.

> **Warning:** this is for oscar on LineageOS 24.0 only. Never flash a
> generic GKI KernelSU/BakaSU zip on this phone — its kernel is
> 5.4 non-GKI and needs this device-specific build. Never relock the
> bootloader with a custom ROM; that bricks the phone. The boot warning
> at startup is Realme's unlocked-bootloader warning; root and hiding
> modules cannot remove it.

---

## Pinned versions (updated regularly)

This table is the single place to check what the builder currently
uses. When a pin changes, this table, `build.sh` and the Run
workflow screen text are updated together.

| Component | Pinned version | Commit |
|---|---|---|
| BakaSU (default, empty box) | 35309 | `963810b7a14406599ced98b8d64107921b01a951` |
| BakaSU latest stable (paste to use) | v1.0.0 / 35341 | `5a0e8dd6cbfe62690d8060a3c3e98d35fe686eac` |
| SUSFS (ticked build) | v2.4.0 | backport patch in `patches/` |
| LineageOS kernel | auto-detected | exact commit of latest oscar build |
| AnyKernel3 | pinned | `41f04bdb4ee30a44e429c2c1131d5e8bb32b15f1` |
| Compiler | clang r596125 | same as LineageOS 24 |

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

## 1. Fork this repo and build your own

You do not need the owner's permission or files — build it yourself
from your own fork, so you can read every line that runs:

1. On this repository's GitHub page, click **Fork** (top right) →
   **Create fork**. You now have your own copy under your account.
2. In **your** fork, open the **Actions** tab. GitHub disables
   workflows in forks by default: click the green
   **"I understand my workflows, enable them"** button.
3. Read `build.sh` and `.github/workflows/build.yml` before running
   anything. They download the LineageOS kernel, BakaSU, AnyKernel3
   and the clang compiler from the official sources listed under
   "Sources and credits", and nothing else. No secrets or tokens
   are needed; the workflow only reads code and uploads the zip
   artifact to your own repo.
4. Build with section 2 below. Public forks get unlimited free
   Actions minutes; private repos have a monthly limit.
5. When this upstream repo improves, use **Sync fork** on your fork
   to pull the changes, then re-read the diff before building —
   especially `build.sh`, `patches/` and `anykernel/anykernel.sh`.

Building from your own fork means the zip on your phone was made
by code you inspected, on your account. That is the safest way to
use this project.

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

There is **no automatic schedule**: builds run only when a person
starts them, so every zip is a deliberate choice.

**Releases:** with the **Publish a GitHub Release** box ticked
(the default), the finished build is also published on the repo's
**Releases** page: the ready-to-flash zip, its `.sha256`, and
`BUILD-INFO.txt`, with release notes listing the exact LineageOS
build, kernel commit, BakaSU version + commit, SUSFS version and
SHA256 inside. That page is the permanent download location —
Actions artifacts are deleted by GitHub after 90 days, Releases
are not. Untick the box for a private test build that should not
be published. The workflow declares `contents: write` permission
for this one step; it only ever publishes to the repo it runs in
(your fork), using GitHub's built-in token. No secrets needed.

### How do I know the zip matches my phone?

The run summary and `BUILD-INFO.txt` list the exact LineageOS build
name, kernel release, kernel commit, BakaSU version + commit, and
SUSFS version inside that zip. To compare with the phone:

1. Phone: **Settings → About phone → LineageOS version**. Its date
   should match the LineageOS build named in the summary
   (for example `20261221` in both).
2. If the dates differ, compare kernel commits instead: same kernel
   commit as your current working zip = the zip still matches, even
   across weekly builds. Different commit = rebuild before flashing.
3. Do **not** trust the kernel version shown in the BakaSU manager
   if SUSFS/BRENE uname spoofing is on — it can display a fake
   string on purpose. The LineageOS version date in Settings is
   the reliable check.
4. Manager app version must equal the BakaSU version in the
   summary. Update the manager after flashing and rebooting.

## 3. Install the matching BakaSU manager

Kernel and manager must be the same BakaSU version; the build
summary shows the version number (for example `35309`, or `35341`
for BakaSU v1.0.0). Get the manager from the official project,
<https://github.com/Baka-SU/BakaSU> (Releases), or tap the update
banner inside the manager **after** flashing the new kernel and
rebooting. Uninstalling the manager does not remove root.

## 4. Flashing the zip (three ways)

This is a standard AnyKernel3 zip. It can be flashed three ways.
Only the first has been tested on oscar by this project's owner;
the other two are how AnyKernel3 zips are normally flashed on
other devices and are **untested on oscar** — if you use them,
report back what happened.

**Prerequisites for all ways:** unlocked bootloader, LineageOS 24.0
on oscar, a zip whose summary matches your LineageOS build
(section 2), data backed up off the phone, and a rescue kit
(section 6). Prepare the zip **before** a LineageOS update, never
after. An OTA replaces the kernel (and the recovery on the new
slot), so root is gone until you flash this zip again.

### Way A — Custom recovery (OrangeFox / TWRP) — tested on oscar

1. Back up the **Boot** partition in recovery. That backup is
   your way back.
2. Install the LineageOS update. If your recovery offers
   "reflash recovery after update", use it — otherwise the OTA
   replaces it with LineageOS recovery on the new slot.
3. Reboot to recovery (new slot) → Install → choose the BakaSU
   zip → swipe. Do not tick any wipe, dm-verity or encryption
   options.
4. Reboot to system. Manager should say **Working**. Check the
   basics: Wi-Fi, mobile data, camera, fingerprint, charging,
   sound, and any services you depend on.

### Way B — adb sideload from LineageOS recovery — untested on oscar

No custom recovery needed; a computer with `adb` (Android
platform-tools) is required.

1. Reboot to LineageOS recovery → **Apply update** →
   **Apply from ADB**.
2. On the computer: `adb sideload BakaSU-....zip`
3. LineageOS recovery will warn **"Signature verification
   failed"** and ask whether to continue. That is expected for
   add-on zips not signed with LineageOS's key — the LineageOS
   wiki documents this prompt for add-ons and says to choose
   **Continue**. Only continue if the filename and SHA256 match
   the release notes exactly; for the LineageOS ROM zip itself, a
   signature failure means stop and re-download.
4. `adb` may stop around 47% with a "failed to read command"
   message even on success — judge by the phone's screen, not the
   computer.
5. Reboot to system and check the basics as in Way A.
   Note: this way has no Boot backup step, so keep the stock
   `boot.img` from your exact build on the computer as rescue.

### Way C — Kernel flasher app from Android — untested on oscar

If the phone is already rooted, an app such as
[Kernel Flasher](https://github.com/capntrips/KernelFlasher) can
flash an AnyKernel3 zip from inside Android (grant it root,
choose the zip, flash to the **active** slot, reboot). This is
the method KernelSU's own installation guide describes for
AnyKernel3 zips. For an OTA: install the update, do **not**
reboot yet, flash the zip to the **inactive** slot with the app,
then reboot — root survives the update in one go. Getting the
slot choice wrong flashes the wrong slot, so if you are unsure,
use Way A instead.

Whichever way you used: refresh your rescue kit (section 6) with
the stock images from the new LineageOS build. See
`UPDATE-ROUTINE.md` for the checklist version.

## 5. Updating BakaSU itself

1. Open <https://github.com/Baka-SU/BakaSU/releases>. Take the
   newest **stable** release, never a beta/pre-release.
2. On the release page, tap the short commit ID next to the tag and
   copy the full commit ID from the commit page.
3. Actions → Run workflow → paste it into **BakaSU version**, tick
   SUSFS if that is your daily build → Run.
4. Download the zip, back up Boot, flash it (section 4), reboot.
5. Then update the manager to the matching version (update banner
   in the app, or the release APK).
6. Keep the previous zip + manager as fallback for about a week.
   If the build fails with a new BakaSU, the integration patches in
   `patches/` may need adjusting — that is maintainer work.

## 6. Rescue kit and recovery

Keep copies on the phone **and** a computer:

- Proven plain zip, and the SUSFS zip once it has proven itself
- Matching manager APK
- Your recovery image (for example `OrangeFox-R12.0-Unofficial-oscar.img`,
  or the LineageOS `vendor_boot.img` if you use stock recovery)
- Stock `boot.img`, `dtbo.img`, `vbmeta.img`, `vendor_boot.img`
  from the exact installed LineageOS build
- Any module zips you rely on (for example BRENE)

If the phone bootloops or hardware stops working after a flash:
restore the Boot backup in your custom recovery, or reflash the
previous proven zip by any method in section 4. Data is not
touched by any of this. If custom recovery is gone (LineageOS
recovery instead), flash the stock `boot.img` from your exact
build with fastboot from a computer
(`fastboot flash boot boot.img`), then reinstall recovery if you
want it. Fastboot flashes images, not zips — never try to
fastboot-flash this zip itself.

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
| `.github/workflows/build.yml` | GitHub Actions workflow: inputs, artifact + summary upload. |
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
- A recovery: OrangeFox (R12.0 unofficial oscar build, tested by
  the owner), TWRP, or stock LineageOS recovery via adb sideload.
- Optional, for flashing from Android:
  [Kernel Flasher](https://github.com/capntrips/KernelFlasher).
- Optional hiding module: [BRENE](https://github.com/rrr333nnn333/BRENE)
  by rrr333nnn333 (v0.0.78 supports SUSFS 2.4.0).
- Optional app-list hiding: HMA-OSS plus a Zygisk module, only if
  a real app requires that layer.

This project only packages other people's open-source work for one
device. The builder scripts and documentation in this repo are
licensed under the **GNU General Public License v3.0** (see
`LICENSE`). The components it downloads and builds keep their own
licenses: the Linux kernel is GPL-2.0 (with the Linux syscall
note), BakaSU is GPL-3.0, SUSFS and AnyKernel3 are GPL-family —
read each project's own license before redistributing anything.
If you fork this for another device, change the device assert,
defconfig, kernel source and patches — do not just rename it.

## Status

Proven on RMX3471, LineageOS 24.0 build 20261214
(kernel `5.4.302-qgki-g22bfaae83596`): plain BakaSU 35309 and the
SUSFS v2.4.0 test build both boot and work. Anything newer than
that is a test build until it has passed the basics on the phone —
keep the proven zip as fallback.
