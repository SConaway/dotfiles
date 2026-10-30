# Shell debugging notes

## Ctrl-C sometimes hangs the terminal

### Root causes found (2026-06-24)

**bgnotify plugin** (now disabled) — two issues:
- `bgnotify_formatted` had `sleep 5; return` for gg/vim commands, causing a guaranteed 5s freeze after lazygit/nvim sessions
- `bgnotify_end` called `lsappinfo` (talks to WindowServer) synchronously in `precmd` after any command ≥5s; lsappinfo can stall intermittently on macOS

**Zellij completions** — `zellij setup --generate-completion zsh` was running inline on every shell start; now cached to `~/.cache/zellij_comp.zsh`

### Applied

**`COMPLETION_WAITING_DOTS`** — now disabled in `zshrc`. It turns off line-wrap before running completion, and if Ctrl-C interrupts it, line-wrap stays off. Not reproduced, just removed as a plausible cause.

### Things ruled out
- stty corruption (TUI killed by Ctrl-C leaving raw mode / echo-off): tested in a pty (2026-10-30) with `stty -echo -icanon` run as a command. zsh already restores tty modes at the next prompt without any hook, so a `preexec`/`precmd` stty save/restore adds nothing for foreground commands.
- oh-my-zsh auto-update: noop (nix store isn't a git repo, exits early)
- atuin precmd: runs `atuin history end` async (`&`), not blocking
- git / gitfast plugins: no precmd hooks, just aliases
- zsh-syntax-highlighting: only `main` highlighter enabled, not expensive
