# Multi-monitor HDMI layout via i3 config

- **Date:** 2026-11-30 22:30
- **Developer:** agent session
- **Topic:** dotfiles

## Request

User asked for a plan to detect HDMI on this machine to run multiple monitors. Followed up the previous HDMI-firmware session (`2026-11-30-2140--hdmi-firmware-x11-i3wm-review.md`), which had only added HDMI auto-enable to the live-ISO generated `~/.xinitrc` without placement logic.

## Clarifications asked before planning

1. **Target:** i3 config (not xinitrc, not both) — user chose i3 config.
2. **Position:** HDMI to the right of eDP.
3. **Detection:** auto-detect count of connected outputs.

## Implementation (user-approved)

Three files touched.

### 1. New: `i3/.config/i3/monitor-layout.sh`

- POSIX `sh` script, executable.
- Reads `xrandr --query`, picks the first connected output whose name starts with `eDP` and the first with `HDMI`, sets eDP as primary with `--auto`, and places the HDMI output `--right-of` the eDP.
- Exits silently if `xrandr` is missing, no output is connected, or no eDP exists.
- No hardcoded port names. Handles both old `HDMI-N` and any name beginning with `HDMI` (e.g. `HDMI-A-1`).
- Verified with `bash -n`; `shellcheck` is not installed on the host so a Docker run was not possible (daemon socket missing, per the previous session's note).

### 2. Updated: `i3/.config/i3/config`

- Added `exec --no-startup-id ~/.config/i3/monitor-layout.sh` directly after the `exec --no-startup-id picom` line.
- Used `exec` (not `exec_always`) so the layout is not re-applied on every config reload — connecting a new monitor requires an i3 restart, which is the user's manual workflow.

### 3. Cleaned up: `arch_live_iso_setup.sh`

- Removed the redundant HDMI auto-enable block from the generated `~/.xinitrc` (previously lines 210–216). The new i3 script handles detection + placement, so the xinitrc block was duplicative.
- Updated the dry-run message at `write_xinitrc()` to drop "HDMI detection" from the description.

## Verification

- `bash -n` on both `monitor-layout.sh` and `arch_live_iso_setup.sh` — no syntax errors.
- Docker verification (full shellcheck + dry-run) was skipped because the Docker daemon socket is unavailable on the host, same blocker as the previous session. Remaining risk: `monitor-layout.sh` has not been run end-to-end with a real HDMI device.

## Open threads

- Re-run shellcheck + dry-run inside Docker once a daemon is available.
- Manual test: connect HDMI, run `~/.config/i3/monitor-layout.sh` and confirm the laptop screen is primary and HDMI is positioned to its right.
- 3+ monitor case is out of scope; this script only handles eDP + the first HDMI.
- `screenlayout/.screenlayout/{16by10,4by3}.sh` are still hardcoded for `eDP` + `DisplayPort-3` and are unrelated to this HDMI flow — leave alone unless the user asks.
- No new decision to record in `.ai/decisions/`; this is a continuation of the HDMI-detection work from the previous session.
