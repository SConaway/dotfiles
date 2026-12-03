#!/usr/bin/env bash
# Status line:
#   line 1: model · directory (git branch)
#   line 2: context, session (5h) and weekly (7d) usage bars
exec python3 -c '
import json, os, subprocess, sys, time

try:
    d = json.load(sys.stdin)
except Exception:
    d = {}

DIM, RST, CYAN = "\033[2m", "\033[0m", "\033[36m"
FULL, EMPTY = chr(0x25b0), chr(0x25b1)

def color(p):
    return "\033[32m" if p < 50 else "\033[33m" if p < 80 else "\033[31m"

def reset(ts, weekly):
    if not ts:
        return ""
    s = max(0, int(ts - time.time()))
    dd, hh, mm = s // 86400, s % 86400 // 3600, s % 3600 // 60
    if weekly and dd:
        return f"{dd}d{hh:02d}h"
    return f"{s // 3600}h{mm:02d}m" if s >= 3600 else f"{mm}m"

def part(label, p, r="", width=10):
    if p is None:
        dashes = "-" * width  # not inline: nested quotes need Python 3.12+
        return f"{label} {DIM}{dashes} --{RST}"
    n = max(0, min(width, round(p / 100 * width)))
    c = color(p)
    bar = f"{c}{FULL * n}{RST}{DIM}{EMPTY * (width - n)}{RST}"
    return f"{label} {bar} {c}{round(p)}%{RST}" + (f" {DIM}· {r}{RST}" if r else "")

SEP = f" {DIM}|{RST} "

# ── line 1: model, directory, branch ────────────────────────────────────────
model = (d.get("model") or {}).get("display_name") or "Claude"
cwd = (d.get("workspace") or {}).get("current_dir") or d.get("cwd") or ""
home = os.path.expanduser("~")
short = "~" + cwd[len(home):] if cwd == home or cwd.startswith(home + "/") else cwd
branch = ""
if cwd:
    try:
        branch = subprocess.run(
            ["git", "-C", cwd, "branch", "--show-current"],
            capture_output=True, text=True, timeout=1,
        ).stdout.strip()
    except Exception:
        pass
line1 = f"{CYAN}{model}{RST}"
if short:
    line1 += f" {DIM}·{RST} {short}"
if branch:
    line1 += f" {DIM}({RST}{branch}{DIM}){RST}"

# ── line 2: usage bars ──────────────────────────────────────────────────────
rl = d.get("rate_limits") or {}
fh, sd = rl.get("five_hour") or {}, rl.get("seven_day") or {}
ctx = (d.get("context_window") or {}).get("used_percentage")
line2 = SEP.join([
    part("C", ctx),
    part("S", fh.get("used_percentage"), reset(fh.get("resets_at"), False)),
    part("W", sd.get("used_percentage"), reset(sd.get("resets_at"), True)),
])

print(line1)
print(line2)
'
