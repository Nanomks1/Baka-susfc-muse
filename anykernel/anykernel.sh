### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers
#
# BakaSU kernel for Realme 9 Pro 5G (oscar) - LineageOS 24.0 ONLY.
# This zip replaces ONLY the kernel (Image) inside the boot partition.
# It does NOT touch vendor_boot (that is where recovery lives),
# dtbo, or any other partition. The ramdisk and DTB already inside
# your boot image are kept exactly as they are.

### AnyKernel setup
# global properties
properties() { '
kernel.string=__KERNEL_STRING__
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=oscar
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; } # end properties


### AnyKernel install
# boot shell variables
BLOCK=boot;
IS_SLOT_DEVICE=1;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;
NO_MAGISK_CHECK=1;

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh;

# boot install: split_boot + flash_boot swaps only the kernel image,
# without unpacking/repacking the ramdisk.
split_boot;
flash_boot;
## end boot install
