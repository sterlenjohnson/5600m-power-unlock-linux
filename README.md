# Radeon Pro 5600M power-cap unlock (Linux, MacBookPro16,4)

Restores the 20–50 W power-cap range on kernel 7.3.4 (each new kernel series
may need a new script). Two fixes: `t2smc` binds the SMC again, and a patched
amdgpu restores the range the driver collapsed to 50–50 W.

## Install

```bash
sudo ./install.sh            # daemon side: macsmc blacklist, t2smc autoload, patched daemon
./build-amdgpu-patched.sh    # builds ~/amdgpu-patched.ko.xz for the running kernel
sudo cp ~/amdgpu-patched.ko.xz /lib/modules/$(uname -r)/kernel/drivers/gpu/drm/amd/amdgpu/amdgpu.ko.xz
sudo depmod -a $(uname -r)
sudo reboot
```

## Verify

```bash
cat /sys/class/drm/card*/device/hwmon/hwmon*/power1_cap_min   # 20000000
cat /sys/class/drm/card*/device/hwmon/hwmon*/power1_cap       # 40000000 (daemon held)
lact cli -g 0 power-limit get                                # 40W (20W to 50W)
```

## LACT

LACT reads the same sysfs range and writes `power1_cap` directly — after the
unlock its slider works over the full 20–50 W. But run **one writer only**:
in fixed mode the daemon re-asserts its cap every 10 s and overwrites LACT
within seconds (LACT likewise reverts unconfirmed changes). Default here:
daemon owns the cap (`--dgpu-cap-w 40` in `10-mode.conf`) — leave LACT's
power limit alone. For pure LACT control instead: `sudo systemctl disable
--now t2-zonepower` and set the cap in LACT.

## Rollback

Restore the stock module backup, remove the installed drop-ins/blacklist,
reboot. Details and full investigation: campaign report sections 21–23 in
the intel-mac-llama repo.

## Reference snapshots

- `reference/kernel-7.2/` — Oct 2026 working kit (7.2.8, range 20–50 W)
- `reference/kernel-7.3.4/` — Dec 2026 verified kit (this snapshot)
