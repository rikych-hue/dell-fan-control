# dell-fan-control

Automatic fan control daemon for Dell Precision laptops on Linux.

On Linux, the `dell_smm_hwmon` kernel driver exposes Dell's fans through sysfs
but provides no automatic temperature-based control — fans stay at whatever speed
they were last set to. This daemon fills that gap without requiring any extra
packages beyond a standard Linux installation.

Tested on: **Dell Precision 7730** (Xeon E-2186M, Quadro P5200, Ubuntu 26.04)

> For battery charge threshold protection see the companion project:
> [dell-battery-threshold](https://github.com/rikych-hue/dell-battery-threshold)

---

## How it works

A lightweight bash daemon runs every 4 seconds, reads CPU and GPU temperature,
and sets fan speed through `dell_smm_hwmon`. It uses hysteresis to prevent fans
from constantly switching levels during borderline temperatures.

| Temperature | PWM | Fan speed |
|---|---|---|
| < 65°C | 128 | ~1980 RPM (quiet) |
| 65–77°C | 192 | ~2300 RPM (light load) |
| ≥ 78°C | 255 | ~3700 RPM (active cooling) |
| ↓ ≤ 60°C (from high) | 128 | back to quiet |
| ↓ ≤ 55°C (from mid) | 128 | back to quiet |

Safety measures:
- If the service crashes, `ExecStopPost` immediately sets fans to maximum
- systemd watchdog kills and restarts the daemon if it hangs for over 30 seconds
- Sensor paths are re-discovered automatically after suspend/resume

---

## Requirements

- `dell_smm_hwmon` kernel module (included in standard Ubuntu/Debian kernels)
- `nvidia-smi` for GPU temperature monitoring (optional — CPU-only works without it)
- systemd

---

## Installation

```bash
git clone https://github.com/rikych-hue/dell-fan-control.git
cd dell-fan-control
sudo bash install.sh
```

---

## Configuration

Edit `src/dell-fan-control` to adjust temperature thresholds:

```bash
T_HIGH=78      # activate high speed above this °C
T_MID=65       # activate mid speed above this °C
T_DROP_HIGH=60 # drop from high to low below this °C
T_DROP_MID=55  # drop from mid to low below this °C
```

After editing, re-run `sudo bash install.sh` to apply.

---

## Uninstall

```bash
sudo bash uninstall.sh
```

---

## Monitoring

```bash
# Live log of fan level changes
journalctl -t dell-fan-control -f

# Current temperatures and fan speeds
sensors
```

---

## FAQ

**Q: Why not use `fancontrol` from lm-sensors?**
`fancontrol` requires `pwm_enable=2` (hardware auto-mode). On Dell Precision
hardware this returns `EINVAL` — the BIOS does not expose this mode through
the hwmon interface. A userspace daemon is the only option available without
patching the kernel driver.

**Q: Why not use i8kutils / i8kmon?**
i8kutils controls fans via `/proc/i8k` in 3 discrete BIOS levels. This project
does the same via the `hwmon` sysfs interface, adds GPU monitoring, integrates
with systemd notify and watchdog, and has no extra dependencies.

**Q: What if the daemon crashes?**
`ExecStopPost` in the service unit immediately sets both fans to PWM 255 (full
speed) on any exit. The systemd watchdog also kills and restarts the script if
it stops responding within 30 seconds. The hardware is never left unprotected.

**Q: The fans are loud at full speed — can I raise the high threshold?**
Yes. Edit `T_HIGH=78` to a higher value (e.g. 82). Stay below 85°C for Xeon
E-2186M as the CPU begins throttling near 90°C.

**Q: Why does `pwm1` read back 128 even after I write 192?**
The `dell_smm_hwmon` driver maps arbitrary PWM values to its internal BIOS
fan-level representation and reports the canonical value back. The fan RPM
does change — the readback just reflects the driver's internal state.

**Q: Does this work on other Dell models?**
Any Dell laptop with `dell_smm_hwmon` support should work. Fan RPMs at each
PWM level may differ — check with `sensors` after installing. Pull requests
with results from other models are welcome.

**Q: Non-NVIDIA GPU?**
Swap the `nvidia-smi` line in `src/dell-fan-control` for your GPU tool:
- AMD: `rocm-smi --showtemp | awk '/Temperature/{print $NF}'`
- Intel iGPU: `cat /sys/class/drm/card0/device/hwmon/*/temp1_input | head -1 | awk '{print int($1/1000)}'`

---

## Stress test results (Precision 7730)

| Scenario | CPU | Fan speed |
|---|---|---|
| Idle | 60–66°C | 1980 RPM |
| Full CPU load (12 cores, 2 min) | 82–84°C | 3695 RPM |
| Cooldown | 66°C | 2283 RPM |

---

## Contributing

If you tested this on a different Dell model, open an issue with:
- Model name and generation
- CPU and GPU
- Fan RPM observed at PWM 128, 192, and 255

The goal is a tool anyone can read, understand, and trust — contributions that
keep it simple and clear are always welcome.

---

## Disclaimer

This project was built for personal use on a specific machine and shared in case
it helps others in the same situation. It worked for me — but hardware varies,
kernels vary, and every system is different.

**Use it at your own risk.** You are responsible for anything that happens to
your hardware as a result of using this software. Read the code before running
it with root privileges. If something breaks, neither the author nor any
contributor can be held responsible.

If you are not comfortable modifying low-level hardware settings, this project
may not be for you.

---

## License

MIT
