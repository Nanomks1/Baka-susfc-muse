#!/usr/bin/env bash
# BakaSU kernel builder for Realme 9 Pro 5G (oscar), LineageOS 24.0.
# Pinned versions below; see README "Pinned versions".
# IMPORTANT: if you change a pin, update README and the workflow
# screen text in the same commit, so they never disagree.

set -euo pipefail

BAKASU_PINNED_REF="963810b7a14406599ced98b8d64107921b01a951"
BAKASU_VERSION_MODE="${BAKASU_VERSION_MODE:-pinned}"
BAKASU_REF="${BAKASU_REF:-}"

KERNEL_BRANCH="${KERNEL_BRANCH:-lineage-24.0}"

KERNEL_COMMIT_PIN="${KERNEL_COMMIT_PIN:-}"

SUSFS="${SUSFS:-0}"
case "$SUSFS" in
  0|1) ;;
  *) echo "ERROR: SUSFS must be 0 or 1 (got: $SUSFS)"; exit 1 ;;
esac

KERNEL_REPO="https://github.com/LineageOS/android_kernel_realme_sm6375.git"
BAKASU_REPO="https://github.com/Baka-SU/BakaSU.git"
ANYKERNEL3_REPO="https://github.com/osm0sis/AnyKernel3.git"
ANYKERNEL3_REF="41f04bdb4ee30a44e429c2c1131d5e8bb32b15f1"

CLANG_VERSION="r596125"
CLANG_BRANCH="main-kernel"
CLANG_REPO="https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86"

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
TARGET_KERNEL_COMMIT="$KERNEL_COMMIT_PIN"
LOS_BUILD="unknown (kernel commit was pinned manually)"
if [ -z "$TARGET_KERNEL_COMMIT" ]; then
  DETECTED="$(python3 - <<'PYEOF' 2>/dev/null || true
import json, re, urllib.request
api = "https://download.lineageos.org/api/v2/devices/oscar/builds"
builds = json.load(urllib.request.urlopen(api, timeout=30))
candidates = [b for b in builds if str(b.get("version","")).startswith("24.")]
if not candidates:
    raise SystemExit("no LineageOS 24 oscar build found")
latest = sorted(candidates, key=lambda b: b["date"], reverse=True)[0]
manifest_url = [f["url"] for f in latest["files"]
                if f["filename"] == "build-manifest.xml"][0]
xml = urllib.request.urlopen(manifest_url, timeout=30).read().decode()
m = re.search(r'android_kernel_realme_sm6375"[^>]*revision="([0-9a-f]{40})"', xml)
rom = [f["filename"] for f in latest["files"]
       if f["filename"].endswith("-signed.zip")]
print((m.group(1) if m else "") + "|" + (rom[0] if rom else latest["date"]))
PYEOF
)"
  TARGET_KERNEL_COMMIT="${DETECTED%%|*}"
  if [ -n "$TARGET_KERNEL_COMMIT" ]; then LOS_BUILD="${DETECTED#*|}"; fi
fi
if [ -n "$TARGET_KERNEL_COMMIT" ]; then
  echo "Building exact kernel commit: $TARGET_KERNEL_COMMIT"
else
  echo "ERROR: could not read the LineageOS build manifest, so the"
  echo "exact kernel commit is unknown. Refusing to guess: a zip built"
  echo "from the wrong commit can break Wi-Fi/camera on the phone."
  echo "Try again later, or pin KERNEL_COMMIT_PIN to a known commit."
  exit 1
fi
case "$TARGET_KERNEL_COMMIT" in
  *[!0-9a-f]*|"")
    echo "ERROR: kernel commit '$TARGET_KERNEL_COMMIT' is not a full commit ID."
    exit 1 ;;
esac
if [ "${#TARGET_KERNEL_COMMIT}" -ne 40 ]; then
  echo "ERROR: kernel commit must be the full 40-character ID."
  exit 1
fi
if [ -d kernel/.git ]; then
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
echo "-g$(git -C kernel rev-parse --short=12 HEAD)" > kernel/.scmversion
EXPECTED_RELEASE="${KERNEL_VERSION}-qgki-g$(git -C kernel rev-parse --short=12 HEAD)"
echo "Kernel release string will be: $EXPECTED_RELEASE"

# ---------------------------------------------------------------------
if [ -z "$BAKASU_REF" ]; then
  if [ "$BAKASU_VERSION_MODE" = "latest-stable" ]; then
    BAKASU_REF="$(python3 - <<'PYEOF' 2>/dev/null || true
import json, urllib.request
api = "https://api.github.com/repos/Baka-SU/BakaSU/releases/latest"
rel = json.load(urllib.request.urlopen(api, timeout=30))
print(rel["tag_name"])
PYEOF
)"
    if [ -z "$BAKASU_REF" ]; then
      echo "ERROR: could not read the latest stable BakaSU release."
      echo "Refusing to guess. Try again, or use the pinned version."
      exit 1
    fi
    echo "Latest stable BakaSU release: $BAKASU_REF"
  else
    BAKASU_REF="$BAKASU_PINNED_REF"
  fi
fi
log "3/7 Downloading BakaSU ($BAKASU_REF)"
# ---------------------------------------------------------------------
if [ -d bakasu/.git ]; then
  git -C bakasu fetch -q --tags origin
else
  git clone --filter=blob:none "$BAKASU_REPO" bakasu
fi
if ! git -C bakasu rev-parse -q --verify "$BAKASU_REF^{commit}" > /dev/null; then
  echo "ERROR: BakaSU version '$BAKASU_REF' was not found."
  echo "Use the full commit ID from a stable BakaSU release page"
  echo "(40 characters), or leave the box empty for the pinned version."
  exit 1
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
if [ "$SUSFS" = 1 ]; then
  BAKASU_CONFIG="$REPO_DIR/config/bakasu-susfs.config"
else
  BAKASU_CONFIG="$REPO_DIR/config/bakasu.config"
fi
kernel/scripts/kconfig/merge_config.sh -m -O kernel/out kernel/out/.config \
  "kernel/arch/arm64/configs/$KERNEL_CONFIG_FRAGMENT" \
  "$BAKASU_CONFIG"
make -C kernel "${MAKE_ARGS[@]}" olddefconfig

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

make -C kernel "${MAKE_ARGS[@]}" headers_install \
  INSTALL_HDR_PATH="$WORK_DIR/kernel/out/usr" > /dev/null
[ -f kernel/out/usr/include/linux/unistd.h ] || {
  echo "ERROR: headers_install did not produce UAPI headers"; exit 1; }

# ---------------------------------------------------------------------
log "6/7 Building the kernel (this takes a while)"
# ---------------------------------------------------------------------
make -C kernel "${MAKE_ARGS[@]}" -j"$JOBS" Image dtbs modules

IMAGE="$WORK_DIR/kernel/out/arch/arm64/boot/Image"
[ -f "$IMAGE" ] || { echo "ERROR: Image was not produced"; exit 1; }
file "$IMAGE" || true
strings "$IMAGE" | grep -m1 'Linux version [0-9]' || true
if ! strings "$IMAGE" | grep -iE 'kernelsu|bakasu' > /dev/null; then
  echo "ERROR: BakaSU strings not found in Image - integration failed"; exit 1
fi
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
# IMPORTANT: zip must contain only Image + installer. Extra dtb/
# vendor_ramdisk files would make AnyKernel3 flash vendor_boot.
if [ "$SUSFS" = 1 ]; then
  KERNEL_STRING="BakaSU $KSU_VERSION + SUSFS v2.4.0 TEST for oscar - LineageOS 24 - kernel $KERNEL_VERSION - $BUILD_DATE"
  ZIP_NAME="BakaSU-SUSFS-oscar-LOS24-${KERNEL_VERSION}-g$(git -C kernel rev-parse --short=12 HEAD)-${BUILD_DATE}-ksu${KSU_VERSION}.zip"
else
  KERNEL_STRING="BakaSU $KSU_VERSION for oscar - LineageOS 24 - kernel $KERNEL_VERSION - $BUILD_DATE"
  ZIP_NAME="BakaSU-oscar-LOS24-${KERNEL_VERSION}-g$(git -C kernel rev-parse --short=12 HEAD)-${BUILD_DATE}-ksu${KSU_VERSION}.zip"
fi
sed -i "s|__KERNEL_STRING__|$KERNEL_STRING|" ak3-zip/anykernel.sh

(cd ak3-zip && zip -r9 -q "$OUT_DIR/$ZIP_NAME" .)
ZIP_LIST="$(unzip -l "$OUT_DIR/$ZIP_NAME")"
echo "$ZIP_LIST" | grep -q ' Image$' || { echo "ERROR: Image missing from zip"; exit 1; }
if echo "$ZIP_LIST" | grep -qE ' (dtb|dtbo\.img|vendor_ramdisk|vendor_boot\.img)$'; then
  echo "ERROR: dangerous extra file in zip - would touch other partitions"
  exit 1
fi
grep -qx 'device.name1=oscar' ak3-zip/anykernel.sh || {
  echo "ERROR: device assert missing from anykernel.sh"; exit 1; }
grep -qx 'BLOCK=boot;' ak3-zip/anykernel.sh || {
  echo "ERROR: installer is not boot-only"; exit 1; }
echo "Zip contents verified: Image + installer, oscar assert, boot only."
ZIP_SHA256="$(sha256sum "$OUT_DIR/$ZIP_NAME" | cut -d' ' -f1)"
echo "$ZIP_SHA256  $ZIP_NAME" > "$OUT_DIR/$ZIP_NAME.sha256"

if [ "$SUSFS" = 1 ]; then SUSFS_VERSION="v2.4.0"; else SUSFS_VERSION="off (plain build)"; fi
cat > "$OUT_DIR/BUILD-INFO.txt" <<EOF
BakaSU kernel zip for Realme 9 Pro 5G (oscar)
==============================================
Zip file:        $ZIP_NAME
SHA256:          $ZIP_SHA256
LineageOS build: $LOS_BUILD
Kernel:          $EXPECTED_RELEASE
Kernel commit:   $KERNEL_COMMIT
BakaSU version:  $KSU_VERSION
BakaSU commit:   $BAKASU_COMMIT
SUSFS:           $SUSFS_VERSION
Manager app:     must match BakaSU version $KSU_VERSION
Built:           $BUILD_DATE
Builder commit:  ${GITHUB_SHA:-local build}
Compiler:        clang $CLANG_VERSION (same as LineageOS 24)
Kernel config:   $KERNEL_DEFCONFIG + $KERNEL_CONFIG_FRAGMENT
AnyKernel3:      $ANYKERNEL3_REF
Device assert:   oscar only, writes boot partition only

BEFORE FLASHING, CHECK THE MATCH:
1. On the phone: Settings -> About phone -> LineageOS version.
   Its date must match the LineageOS build named above, OR the
   kernel commit must be the same as your current zip's.
2. Do NOT trust the kernel version shown in the BakaSU manager
   if SUSFS/BRENE uname spoofing is on - it can show a fake string.
3. Manager app version must equal the BakaSU version above
   (update manager AFTER flashing and rebooting).
EOF

log "Done"
echo "Zip:        $OUT_DIR/$ZIP_NAME"
echo "SHA256:     $ZIP_SHA256"
echo "LineageOS:  $LOS_BUILD"
echo "Kernel:     $EXPECTED_RELEASE (commit $KERNEL_COMMIT)"
echo "BakaSU:     commit $BAKASU_COMMIT, version code $KSU_VERSION"
if [ "$SUSFS" = 1 ]; then echo "SUSFS:      v2.4.0 (test build)"; else echo "SUSFS:      off (plain build)"; fi
echo "Manager:    install the BakaSU manager app matching version $KSU_VERSION"
echo "            (see README.md - nightly CI build or latest release)"

if [ -n "${GITHUB_OUTPUT:-}" ]; then
  {
    echo "zip_name=$ZIP_NAME"
    echo "zip_sha256=$ZIP_SHA256"
    echo "kernel_version=$KERNEL_VERSION"
    echo "kernel_commit=$KERNEL_COMMIT"
    echo "bakasu_commit=$BAKASU_COMMIT"
    echo "ksu_version=$KSU_VERSION"
    echo "susfs=$SUSFS"
    echo "susfs_version=$SUSFS_VERSION"
    echo "los_build=$LOS_BUILD"
    echo "kernel_release=$EXPECTED_RELEASE"
  } >> "$GITHUB_OUTPUT"
fi
