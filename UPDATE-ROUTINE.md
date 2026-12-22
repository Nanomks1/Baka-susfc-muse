# Update routine — staying safe through future updates

The rule for every update, whatever it is: **never update first
and prepare later. Prepare the zip, then update.**

## The rescue kit (keep copies on the phone AND the work computer)

- Plain BakaSU zip that is proven working on your phone
- SUSFS zip, once it has proven itself for a few days
- BakaSU manager APK matching your kernel version (35309 today)
- Your recovery image (e.g. OrangeFox oscar build)
- Stock `boot.img`, `dtbo.img`, `vbmeta.img`, `vendor_boot.img` from
  the exact LineageOS build installed on the phone
- BRENE zip, once installed
- This builder repo on GitHub (public = unlimited free build minutes)

Refresh the stock images every time you move to a new LineageOS build.

## LineageOS weekly update

1. Do NOT install the OTA yet.
2. Run the builder (Actions → Run workflow, choose susfs or both if that is
   your daily build). It automatically builds the exact kernel
   commit the latest LineageOS build shipped — no guessing.
3. Download the new zip to the phone. Keep the old zip too.
4. Back up Boot in your custom recovery (if you have one).
5. Install the LineageOS update. If you use a custom recovery
   that offers "reflash recovery after update", tick it.
6. Reboot to recovery (this switches to the new slot).
7. Flash the new BakaSU zip. Reboot to system.
8. Check: manager shows Working, Wi-Fi, data, camera, fingerprint.
9. If anything is wrong: restore the Boot backup in recovery, or flash
   the previous zip. Your data is not touched by any of this.

Golden rule: the zip's kernel hash (the `-g...` part) must match the
installed LineageOS build's kernel hash. The builder now guarantees
this for the latest build, but if you install an older LineageOS
build than the latest, pin its exact kernel commit in the
workflow instead of leaving the box empty.

## BakaSU update

1. Never update only the manager app. Manager and kernel must match.
2. When a new BakaSU version is worth taking: put its commit ID in
   the workflow's BakaSU version box, run the build,
   download the matching new manager APK.
3. Flash the new zip (README section 4), reboot, then install the new
   manager. Keep the old zip + old manager as fallback for a week.

## SUSFS / BRENE updates

- BRENE version must support your kernel's SUSFS version
  (today: SUSFS v2.4.0, BRENE v0.0.78).
- Update BRENE alone, reboot, test. Never update BRENE, BakaSU and
  LineageOS in the same evening.
- If BRENE manages SUSFS, keep the manager's built-in SUSFS
  toggles off so they do not fight.

## General resilience

- One change at a time. Test basics after each change.
- Back up important data off the phone regularly; root work never
  touches data, but phones die for other reasons.
- Never relock the bootloader with a custom ROM. It bricks the phone.
- Never flash a generic GKI zip, another phone's zip, or a zip whose
  kernel hash does not match. The zip itself refuses other devices,
  but the hash check is on you.
- Test the GitHub builder once while everything works, so you know
  it works before the day you actually need it.
