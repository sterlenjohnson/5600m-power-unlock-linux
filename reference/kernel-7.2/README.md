# Reference snapshot — kernel 7.2.8 (October 2026, known-good)

The configuration that worked in October 2026 (cap ladder 35/40/45 W,
Event 25 in the 5600M record): kernel **7.2.8-310.t2.fc44**, cap range
**20-50 W**, `t2smc` DKMS module bound directly to APP0001:00, SMC-following
`t2-zone-power` daemon driving the cap. No upstream `macsmc-*` drivers exist
in the 7.2.8/7.2.9 configs, so no blacklist was needed; `90-t2smc.conf`
blacklists only the older `applesmc`.

Contents (all still on disk on the bench box as of 2026-12-10):

- `t2smc-7.2.8.ko` — the October DKMS module binary
  (`/lib/modules/7.2.8-310.t2.fc44.x86_64/extra/t2smc.ko`, vermagic
  `7.2.8-310.t2.fc44.x86_64 SMP preempt mod_unload`, srcversion `6BF034A1...`)
- `t2-modules.conf` — `/etc/modules-load.d/` autoload list of the era
  (`applesmc` commented out, replaced by t2smc)
- `90-t2smc.conf` — `/etc/modprobe.d/` blacklist of `applesmc`
- `t2-zone-power.orig` — the original daemon script, reconstructed by
  reverting the two later patches (hwmon-name widening, fixed-cap retry);
  byte-identical size (14,740 B) to the October original

Kept frozen as the fallback reference. The 7.3.4 snapshot lives in
`reference/kernel-7.3.4/`; root scripts track the newest verified kernel.
