# HDMI firmware / X11 / i3wm directory review

- **Date:** 2026-11-30 21:40
- **Developer:** agent session
- **Topic:** dotfiles

## Request

User asked how to get HDMI firmware to read in `startx` / X11 / i3wm (typed as "iw3m") and asked for a review of this directory. Request is ambiguous between an explanatory review and a config change; no code changes approved yet.

## What was done

Reviewed `README.md`, `arch_live_iso_setup.sh`, `i3/.config/i3/config`, `screenlayout/.screenlayout/{16by10,4by3}.sh`, `polybar/.config/polybar/launch_polybar.sh`, and `xresources/.Xresources`. No source files changed.

## Notable findings

- HDMI/firmware is a kernel-stage concern (KMS + EDID), not something `startx` reads. X11 only consumes outputs the kernel already exposes.
- `arch_live_iso_setup.sh:25` stows `i3 picom polybar rofi alacritty xresources backgrounds nvim tmux` — `screenlayout` is not stowed, so the xrandr scripts never reach the home directory on the live ISO.
- The generated `~/.xinitrc` (`arch_live_iso_setup.sh:200-212`) sets wallpaper, merges X resources, then `exec dbus-launch --exit-with-session i3`. No `xrandr` or screenlayout call runs before i3.
- The i3 config (`i3/.config/i3/config:25-34`) starts picom, xrdb, setxkbmap, dex, polybar, nm-applet; it has no display-layout exec line and the wallpaper lines are commented out.
- Both screenlayout scripts hardcode `eDP` + `DisplayPort-3` and a 2560x1600 mode; they do not handle `HDMI-*`/`HDMI-A-*` output names, and the two files are identical apart from their names.
- `polybar/.config/polybar/launch_polybar.sh` enumerates connected outputs via `xrandr --query`, so it will follow HDMI automatically if the output is connected when i3 starts.
- `README.md:123` installs `linux-firmware` on the permanent Arch install; the live ISO script does not add firmware packages (the ISO image already carries them).

## Follow-up: minimal commands requested

User chose to run/edit files themselves; no edits were made by the agent. Guidance given: verify kernel sees the port with `dmesg | grep -iE 'drm|edid|hdmi'`, list outputs with `xrandr --query`, apply EDID mode with `xrandr --auto`, then optional per-output mode/placement commands. For persistence on the non-persistent live ISO, add `xrandr --auto` to the generated `~/.xinitrc` before the `exec ... i3` line in `arch_live_iso_setup.sh`; a one-off edit to `~/.xinitrc` is lost on reboot.

## Follow-up: repo state check

Only tracked change is `backgrounds/wallpaper.sh`: one `feh` line commented and another uncommented. It is unrelated to HDMI and will not affect the live ISO session — the i3 config's `feh` lines are commented out, the generated `~/.xinitrc` sets `wallpaper.jpg` directly, and `wallpaper.sh` uses a hardcoded `/home/<REDACTED:USERNAME>` path that will not resolve as root on the live ISO. `arch_live_iso_setup.sh` still has no `xrandr` call before `exec ... i3`; the suggested `xrandr --auto` insertion was not applied.

## Implementation (user-approved)

User approved a plan to add HDMI detection to the bootstrap-generated `~/.xinitrc`. Changed `arch_live_iso_setup.sh` only:

- Dry-run message at `write_xinitrc()` now mentions HDMI detection.
- Generated `~/.xinitrc` now runs a guarded `xrandr --query` → `awk '/ connected/'` → `while read` loop before `exec dbus-launch --exit-with-session i3`. It matches connected outputs beginning with `HDMI` and applies `xrandr --output "$output" --auto` (EDID-preferred mode). No hardcoded port names, no new files, no firmware changes.
- `backgrounds/wallpaper.sh` user edit left untouched.

## Verification

Docker-only checks could not run: the Docker CLI is present but the daemon socket is unavailable (`/var/run/docker.sock` missing). Therefore `bash -n`, `shellcheck -x`, and the `--dry-run` smoke test were not executed. Remaining risk: the generated `~/.xinitrc` snippet has not been syntax-checked or run; review of the diff shows correct quoting and placement before `exec i3`.

## Open threads

- Re-run the three Docker checks when a daemon is available.
- Exact symptom still unconfirmed: kernel not detecting HDMI vs X11 not using the connected output vs wrong resolution/refresh; if the port is absent from `xrandr --query`, this change cannot help.
- Layout is extended/mirrored only by X defaults; no explicit `--right-of` placement was added.
- `.ai/index/` has only `README.md` (no generated `toc.md`); no index update needed for this single-file edit.
