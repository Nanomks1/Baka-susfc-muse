#!/usr/bin/env bash
# =====================================================================
#  BakaSU kernel builder for Realme 9 Pro 5G (oscar) - LineageOS 24.0
# =====================================================================
#  Az: you normally never need to edit this file.
#  The ONLY line you may want to change one day is BAKASU_REF below,
#  when you want a newer BakaSU version. Everything else is pinned
#  so the build is the same every time.
# =====================================================================

set -euo pipefail

# ---------------------------------------------------------------------
#  PINNED VERSIONS  (the only section that matters)
# ---------------------------------------------------------------------
# BakaSU version to build. This is a commit ID from
# https://github.com/Baka-SU/BakaSU  (main branch, 2026-12-15).
# To update BakaSU later, replace this ID with a newer commit ID
# from that page. The manager app must match this version - see README.
BAKASU_REF="${BAKASU_REF:-963810b7a14406599ced98b8d64107921b01a951}"

# LineageOS kernel branch for this phone. Leave as lineage-24.0
# unless you move to a newer LineageOS version.
KERNEL_BRANCH="${KERNEL_BRANCH:-lineage-24.0}"

# Exact kernel commit to build. Leave empty (the normal case):
# the builder asks LineageOS which kernel commit its LATEST oscar
# build actually shipped, and builds exactly that one. This matters
# because the branch can move ahead of the released build, and a zip
# built from a newer commit will not match the phone. Only set this
# if Muse tells you a specific commit ID to pin.
KERNEL_COMMIT_PIN="${KERNEL_COMMIT_PIN:-}"

# SUSFS hiding layer: 0 = plain BakaSU (default, proven), 1 = BakaSU
# + SUSFS v2.4.0 test build. On GitHub you pick this with the
# "SUSFS" tick box when running the workflow; you never edit it here.
SUSFS="${SUSFS:-0}"
case "$SUSFS" in
  0|1) ;;
  *) echo "ERROR: SUSFS must be 0 or 1 (got: $SUSFS)"; exit 1 ;;
esac

# Where the sources come from (do not change).
KERNEL_REPO="https://github.com/LineageOS/android_kernel_realme_sm6375.git"
BAKASU_REPO="https://github.com/Baka-SU/BakaSU.git"
ANYKERNEL3_REPO="https://github.com/osm0sis/AnyKernel3.git"
ANYKERNEL3_REF="41f04bdb4ee30a44e429c2c1131d5e8bb32b15f1"

# Compiler: the exact clang LineageOS 24 itself uses to build this
# kernel (platform clang r596125, from Google's prebuilt repo).
CLANG_VERSION="r596125"
CLANG_BRANCH="main-kernel"
CLANG_REPO="https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86"

# Phone kernel configuration, exactly as LineageOS builds it
# (from device/realme/sm6375-common BoardConfigCommon.mk).
KERNEL_DEFCONFIG="vendor/holi-qgki_defconfig"
KERNEL_CONFIG_FRAGMENT="vendor/debugfs.config"
# ---------------------------------------------------------------------

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="${WORK_DIR:-$REPO_DIR/work}"
OUT_DIR="${OUT_DIR:-$REPO_DIR/out}"
JOBS="${JOBS:-$(nproc)}"
BUILD_DATE="$(date +%Y%m%d)"

mkdir -p "$WORK_DIR" "$OUT_DIR"
cd "$WORK_DIR"

log() { printf '\n==> %s\n' "$*"; }

# ---------------------------------------------------------------------
log "1/7 Downloading the compiler (clang $CLANG_VERSION)"
# ---------------------------------------------------------------------
if [ -n "${CLANG_DIR:-}" ] && [ -x "$CLANG_DIR/bin/clang" ]; then
  echo "Using compiler from CLANG_DIR=$CLANG_DIR"
elif [ -x "$WORK_DIR/toolchain/clang-$CLANG_VERSION/bin/clang" ]; then
  CLANG_DIR="$WORK_DIR/toolchain/clang-$CLANG_VERSION"
  echo "Compiler already downloaded, reusing it."
else
  rm -rf "$WORK_DIR/toolchain"
  git clone --depth 1 --filter=blob:none --sparse -b "$CLANG_BRANCH" \
    "$CLANG_REPO" "$WORK_DIR/toolchain"
  git -C "$WORK_DIR/toolchain" sparse-checkout set "clang-$CLANG_VERSION"
  CLANG_DIR="$WORK_DIR/toolchain/clang-$CLANG_VERSION"
fi
export PATH="$CLANG_DIR/bin:$PATH"
clang --version | head -1

# ---------------------------------------------------------------------
log "2/7 Downloading the LineageOS kernel ($KERNEL_BRANCH)"
# ---------------------------------------------------------------------
# Work out the exact kernel commit the latest released LineageOS
# oscar build shipped, from its official build manifest. Building
# that exact commit is what makes the zip match the phone.
TARGET_KERNEL_COMMIT="$KERNEL_COMMIT_PIN"
if [ -z "$TARGET_KERNEL_COMMIT" ]; then
  TARGET_KERNEL_COMMIT="$(python3 - <<'PYEOF' 2>/dev/null || true
import json, re, urllib.request
api = "https://download.lineageos.org/api/v2/devices/oscar/builds"
builds = json.load(urllib.request.urlopen(api, timeout=30))
latest = builds[0]
manifest_url = [f["url"] for f in latest["files"]
                if f["filename"] == "build-manifest.xml"][0]
xml = urllib.request.urlopen(manifest_url, timeout=30).read().decode()
m = re.search(r'android_kernel_realme_sm6375"[^>]*revision="([0-9a-f]{40})"', xml)
print(m.group(1) if m else "")
PYEOF
)"
fi
if [ -n "$TARGET_KERNEL_COMMIT" ]; then
  echo "Building exact kernel commit: $TARGET_KERNEL_COMMIT"
else
  echo "WARNING: could not read the LineageOS build manifest;"
  echo "falling back to the newest commit on $KERNEL_BRANCH."
  echo "Check the kernel hash on the phone before flashing this zip!"
fi
if [ -d kernel/.git ]; then
  # Reuse an earlier download (faster reruns); reset it to a clean
  # state but keep kernel/out so recompiling is incremental.
  if [ -n "$TARGET_KERNEL_COMMIT" ]; then
    git -C kernel fetch --depth 1 origin "$TARGET_KERNEL_COMMIT"
  else
    git -C kernel fetch --depth 1 origin "$KERNEL_BRANCH"
  fi
  if [ "$(git -C kernel rev-parse HEAD)" = "$(git -C kernel rev-parse FETCH_HEAD)" ]; then
    git -C kernel checkout -q -- .
  else
    git -C kernel checkout -q -f FETCH_HEAD
  fi
  git -C kernel clean -fdx -e out
elif [ -n "$TARGET_KERNEL_COMMIT" ]; then
  git init -q kernel
  git -C kernel remote add origin "$KERNEL_REPO"
  git -C kernel fetch --depth 1 origin "$TARGET_KERNEL_COMMIT"
  git -C kernel checkout -q -f FETCH_HEAD
else
  git clone --depth 1 -b "$KERNEL_BRANCH" "$KERNEL_REPO" kernel
fi
KERNEL_COMMIT="$(git -C kernel rev-parse HEAD)"
KERNEL_VERSION="$(make -s -C kernel kernelversion 2>/dev/null || echo unknown)"
echo "Kernel: $KERNEL_VERSION at commit $KERNEL_COMMIT"
# CRITICAL for vendor modules: LineageOS stamps its kernel version as
# e.g. 5.4.302-qgki-g22bfaae83596 (the -g<hash> is the kernel commit),
# and the vendor_dlkm modules on the phone refuse to load if our
# kernel's version string differs by even one character. Our tree is
# "dirty" (BakaSU patch), which would normally append -dirty and
# break Wi-Fi/camera/etc. Pinning .scmversion makes our version
# string identical to the LineageOS build from the same commit.
echo "-g$(git -C kernel rev-parse --short=12 HEAD)" > kernel/.scmversion
EXPECTED_RELEASE="${KERNEL_VERSION}-qgki-g$(git -C kernel rev-parse --short=12 HEAD)"
echo "Kernel release string will be: $EXPECTED_RELEASE"

# ---------------------------------------------------------------------
log "3/7 Downloading BakaSU ($BAKASU_REF)"
# ---------------------------------------------------------------------
# Full history is needed: BakaSU's version number is calculated
# from how many commits its repository has.
if [ -d bakasu/.git ]; then
  git -C bakasu fetch -q origin
else
  git clone --filter=blob:none "$BAKASU_REPO" bakasu
fi
if [ "$(git -C bakasu rev-parse HEAD)" = "$(git -C bakasu rev-parse "$BAKASU_REF^{commit}")" ]; then
  git -C bakasu checkout -q -- .
else
  git -C bakasu checkout -q -f "$BAKASU_REF"
fi
git -C bakasu clean -fdx
BAKASU_COMMIT="$(git -C bakasu rev-parse HEAD)"
KSU_VERSION=$((30000 + $(git -C bakasu rev-list --count HEAD) + 700))
echo "BakaSU commit: $BAKASU_COMMIT"
echo "BakaSU version code (manager must match): $KSU_VERSION"

# ---------------------------------------------------------------------
if [ "$SUSFS" = 1 ]; then
  log "4/7 Adding BakaSU + SUSFS v2.4.0 into the kernel (inline hooks)"
else
  log "4/7 Adding BakaSU into the kernel (manual hooks, no SUSFS)"
fi
# ---------------------------------------------------------------------
cd kernel
if [ "$SUSFS" = 1 ]; then
  # SUSFS kernel-side patch first, then the inline hooks that call
  # BakaSU from inside the SUSFS-hooked code paths.
  git apply "$REPO_DIR/patches/susfs-5.4.patch"
  git apply "$REPO_DIR/patches/bakasu-susfs-inline-hooks.patch"
else
  git apply "$REPO_DIR/patches/bakasu-manual-hooks.patch"
fi
ln -sfn "$WORK_DIR/bakasu/kernel" drivers/kernelsu
cd "$WORK_DIR"

# ---------------------------------------------------------------------
log "5/7 Configuring the kernel the way LineageOS does, plus BakaSU"
# ---------------------------------------------------------------------
MAKE_ARGS=(
  ARCH=arm64
  O="$WORK_DIR/kernel/out"
  CC=clang
  LD=ld.lld
  AR=llvm-ar
  NM=llvm-nm
  OBJCOPY=llvm-objcopy
  OBJDUMP=llvm-objdump
  READELF=llvm-readelf
  STRIP=llvm-strip
  LLVM=1
  LLVM_IAS=1
  CLANG_TRIPLE=aarch64-linux-gnu-
  CROSS_COMPILE=aarch64-linux-gnu-
  CROSS_COMPILE_COMPAT=arm-linux-gnueabi-
)
make -C kernel "${MAKE_ARGS[@]}" "$KERNEL_DEFCONFIG"
# Merge LineageOS's extra fragment, then the BakaSU fragment
# (plain or SUSFS variant).
if [ "$SUSFS" = 1 ]; then
  BAKASU_CONFIG="$REPO_DIR/config/bakasu-susfs.config"
else
  BAKASU_CONFIG="$REPO_DIR/config/bakasu.config"
fi
kernel/scripts/kconfig/merge_config.sh -m -O kernel/out kernel/out/.config \
  "kernel/arch/arm64/configs/$KERNEL_CONFIG_FRAGMENT" \
  "$BAKASU_CONFIG"
make -C kernel "${MAKE_ARGS[@]}" olddefconfig

# Safety checks: refuse to build if the config is not what we expect.
for opt in CONFIG_KSU=y CONFIG_KALLSYMS_ALL=y \
           'CONFIG_LOCALVERSION="-qgki"'; do
  grep -qx "$opt" kernel/out/.config || { echo "ERROR: $opt missing from .config"; exit 1; }
done
if [ "$SUSFS" = 1 ]; then
  grep -qx 'CONFIG_KSU_SUSFS=y' kernel/out/.config || {
    echo "ERROR: CONFIG_KSU_SUSFS=y missing from .config"; exit 1; }
  if grep -qx 'CONFIG_KSU_MANUAL_HOOK=y' kernel/out/.config; then
    echo "ERROR: manual hook and SUSFS are alternatives, both are on"; exit 1
  fi
  echo "Config OK: BakaSU SUSFS inline hooks on."
else
  grep -qx 'CONFIG_KSU_MANUAL_HOOK=y' kernel/out/.config || {
    echo "ERROR: CONFIG_KSU_MANUAL_HOOK=y missing from .config"; exit 1; }
  if grep -qx 'CONFIG_KSU_SUSFS=y' kernel/out/.config; then
    echo "ERROR: SUSFS unexpectedly enabled"; exit 1
  fi
  echo "Config OK: BakaSU manual hooks on, SUSFS off."
fi

# BakaSU builds a small preinit runner against the kernel's UAPI
# headers. Install them now, explicitly, so that step cannot race
# with the main compile and silently disable preinit.
make -C kernel "${MAKE_ARGS[@]}" headers_install \
  INSTALL_HDR_PATH="$WORK_DIR/kernel/out/usr" > /dev/null
[ -f kernel/out/usr/include/linux/unistd.h ] || {
  echo "ERROR: headers_install did not produce UAPI headers"; exit 1; }

# ---------------------------------------------------------------------
log "6/7 Building the kernel (this takes a while)"
# ---------------------------------------------------------------------
# Image = the kernel itself. dtbs = device trees (built to prove they
# compile; they are NOT put in the zip - the ones already on the
# phone stay). modules = vendor drivers (built to prove they still
# match this kernel; also not put in the zip).
make -C kernel "${MAKE_ARGS[@]}" -j"$JOBS" Image dtbs modules

IMAGE="$WORK_DIR/kernel/out/arch/arm64/boot/Image"
[ -f "$IMAGE" ] || { echo "ERROR: Image was not produced"; exit 1; }
file "$IMAGE" || true
strings "$IMAGE" | grep -m1 'Linux version [0-9]' || true
# Note: no grep -q here - with pipefail, grep -q closing the pipe
# early would make strings die with SIGPIPE and fail the check.
if ! strings "$IMAGE" | grep -iE 'kernelsu|bakasu' > /dev/null; then
  echo "ERROR: BakaSU strings not found in Image - integration failed"; exit 1
fi
# Show the module version string: vendor modules on the phone must
# have this exact vermagic or they will refuse to load.
ACTUAL_RELEASE="$(cat kernel/out/include/config/kernel.release)"
echo "Kernel release: $ACTUAL_RELEASE"
if [ "$ACTUAL_RELEASE" != "$EXPECTED_RELEASE" ]; then
  echo "ERROR: release string does not match LineageOS ($EXPECTED_RELEASE)"
  echo "Vendor modules would refuse to load. Aborting."
  exit 1
fi
FIRST_KO="$(find kernel/out -name '*.ko' | head -1 || true)"
if [ -n "$FIRST_KO" ]; then
  echo "Module vermagic: $(strings "$FIRST_KO" | grep '^vermagic=' || echo unknown)"
fi

# ---------------------------------------------------------------------
log "7/7 Packaging the flashable zip (AnyKernel3, boot partition only)"
# ---------------------------------------------------------------------
rm -rf ak3-zip
if [ -d AnyKernel3/.git ]; then
  git -C AnyKernel3 fetch -q origin
else
  git clone --filter=blob:none "$ANYKERNEL3_REPO" AnyKernel3
fi
git -C AnyKernel3 checkout -q -f "$ANYKERNEL3_REF"
git -C AnyKernel3 clean -fdx

mkdir ak3-zip
cp -r AnyKernel3/META-INF AnyKernel3/tools ak3-zip/
cp "$REPO_DIR/anykernel/anykernel.sh" ak3-zip/
cp "$IMAGE" ak3-zip/Image
# IMPORTANT: the zip must contain ONLY the kernel Image besides the
# installer. Adding files named dtb, dtbo.img or vendor_ramdisk
# would make AnyKernel3 also flash vendor_boot (recovery). Never do that.
if [ "$SUSFS" = 1 ]; then
  KERNEL_STRING="BakaSU $KSU_VERSION + SUSFS v2.4.0 TEST for oscar - LineageOS 24 - kernel $KERNEL_VERSION - $BUILD_DATE"
  ZIP_NAME="BakaSU-SUSFS-oscar-LOS24-${KERNEL_VERSION}-${BUILD_DATE}-ksu${KSU_VERSION}.zip"
else
  KERNEL_STRING="BakaSU $KSU_VERSION for oscar - LineageOS 24 - kernel $KERNEL_VERSION - $BUILD_DATE"
  ZIP_NAME="BakaSU-oscar-LOS24-${KERNEL_VERSION}-${BUILD_DATE}-ksu${KSU_VERSION}.zip"
fi
sed -i "s|__KERNEL_STRING__|$KERNEL_STRING|" ak3-zip/anykernel.sh

(cd ak3-zip && zip -r9 -q "$OUT_DIR/$ZIP_NAME" .)
ZIP_SHA256="$(sha256sum "$OUT_DIR/$ZIP_NAME" | cut -d' ' -f1)"
echo "$ZIP_SHA256  $ZIP_NAME" > "$OUT_DIR/$ZIP_NAME.sha256"

log "Done"
echo "Zip:        $OUT_DIR/$ZIP_NAME"
echo "SHA256:     $ZIP_SHA256"
echo "Kernel:     $KERNEL_VERSION (LineageOS commit $KERNEL_COMMIT)"
echo "BakaSU:     commit $BAKASU_COMMIT, version code $KSU_VERSION"
if [ "$SUSFS" = 1 ]; then echo "SUSFS:      v2.4.0 (test build)"; else echo "SUSFS:      off (plain build)"; fi
echo "Manager:    install the BakaSU manager app matching version $KSU_VERSION"
echo "            (see README.md - nightly CI build or latest release)"

# Machine-readable outputs for GitHub Actions.
if [ -n "${GITHUB_OUTPUT:-}" ]; then
  {
    echo "zip_name=$ZIP_NAME"
    echo "zip_sha256=$ZIP_SHA256"
    echo "kernel_version=$KERNEL_VERSION"
    echo "kernel_commit=$KERNEL_COMMIT"
    echo "bakasu_commit=$BAKASU_COMMIT"
    echo "ksu_version=$KSU_VERSION"
    echo "susfs=$SUSFS"
  } >> "$GITHUB_OUTPUT"
fi
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "## BakaSU kernel build finished"
    echo ""
    echo "| | |"
    echo "|---|---|"
    echo "| Zip | \`$ZIP_NAME\` |"
    echo "| SHA256 | \`$ZIP_SHA256\` |"
    echo "| Kernel | $KERNEL_VERSION (LineageOS \`$KERNEL_BRANCH\`, commit \`$KERNEL_COMMIT\`) |"
    echo "| BakaSU | version code **$KSU_VERSION**, commit \`$BAKASU_COMMIT\` |"
    if [ "$SUSFS" = 1 ]; then echo "| SUSFS | v2.4.0 (test build) |"; else echo "| SUSFS | off (plain build) |"; fi
    echo "| Manager app | Must match BakaSU version $KSU_VERSION - see README |"
    echo ""
    echo "Flash the zip in OrangeFox. It only replaces the kernel inside"
    echo "the boot partition - recovery (vendor_boot) is not touched."
  } >> "$GITHUB_STEP_SUMMARY"
fi
