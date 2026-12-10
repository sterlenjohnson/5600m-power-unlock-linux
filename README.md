# Radeon Pro 5600M power-cap unlock (Linux, MacBookPro16,4)

Restores watt-level power-cap control on the 5600M (verified on kernel 7.3.4;
each new kernel series may need a new script - the amdgpu patch is
version-locked to its PPT-layout/config, see `build-amdgpu-patched.sh`),
where it was
lost twice over: the SMC driver stopped binding, and amdgpu collapsed the reported
cap range to 50-50 W. Full investigation: `engine/campaign-2026-12-05-qwen4/IMPROVEMENTS.md`
sections 21-23. This directory is the portable kit; the working copies live in
`~/t2-zone-fix/` on the bench box.

## What was broken

1. **SMC binding race.** Upstream `macsmc-*` drivers (7.2.15+ `.t2` kernels) claim
   APP0001:00 at boot, orphaning the DKMS `t2smc` (same ACPI match). No `t2smc`
   hwmon, no `smc_plimit_raw`, `t2-zonepower` daemon dead, SMC dGPU step parked at
   its 50 W maximum.
2. **Cap range collapse.** Upstream amdgpu change `25f4a46b0c` ("derive stable PPT
   limits from PPTable") derives `power1_cap_min` from the vbios OD power
   percentage; this vbios has no OD power table, so min=max=50 W by construction
   and writes below 50 W are rejected (`Invalid argument`).

## Components

- `99-blacklist-macsmc-upstream.conf` + `modules-load-t2smc.conf` - let DKMS
  `t2smc` bind APP0001:00 again (the October 2026 configuration).
- `t2-zone-power.patched` - daemon: accepts `macsmc_hwmon` as well as `t2smc`,
  and re-asserts the fixed cap every 10 s until it sticks (boot race fix).
- `10-boot-order.conf` - systemd drop-in clearing the boot
  `ConditionPathExists` skip.
- `amdgpu-navi10-ppt-min.patch` - one hunk in `navi10_init_ppt_limits`: when the
  vbios defines no OD power percentages, fall back to a 60% lower bound
  (20 W floor on this 50 W SKU), restoring the pre-refactor range. Rebuild recipe
  in IMPROVEMENTS section 22 (gregkh v7.3.4 + stock config verbatim incl.
  `DEBUG_INFO_BTF_MODULES` and `SCHED_CLASS_EXT`, exact vermagic, CRC32 xz).
- `polystrata-gfx1011.patch` - the two PolyStrata source patches that make its
  HIP engine run on gfx1011 (int8 arch gate + rocBLAS-free projection path);
  see section 23. Unrelated to the cap itself, kept with the kit.
- `install.sh` - installs the daemon-side pieces (not the amdgpu module).

## Result

`power1_cap_min/max/current` = 20/50/40 W, LACT reports the full range, daemon
holds fixed 40 W (mode from the existing `10-mode.conf` drop-in). At 40 W:
decode unchanged vs 50 W, zero thermal governor pauses, 32k prefill faster
wall-clock. Rollback for the module: stock backup + depmod + reboot (section 22).

## Reference snapshots

- `reference/kernel-7.2/` — the original working kit (kernel 7.2.8, Oct 2026):
  t2smc.ko binary, era configs, reconstructed original daemon.
- `reference/kernel-7.3.4/` — frozen known-good kit for kernel 7.3.4
  (verified 2026-12-10). Newer kernel series get their own scripts/snapshots;
  these stay untouched as fallback references.
