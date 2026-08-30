# Configuration ownership

| Concern | User-level target | Verification | Notes |
| --- | --- | --- | --- |
| User CLI path | `~/.zshrc` managed block | New `zsh -ic` finds `gh` and `uv` | Include `~/.local/bin` and Python's user script directory without duplicating PATH entries. |
| Terminal proxy | `~/.zshrc` managed block | New `zsh -ic` prints the expected local proxy | Keep upper- and lower-case variables plus `NO_PROXY` for loopback. |
| Codex proxy | `~/.codex/.env` mode 600 | Inspect keys without printing values; restart Codex | No wrapper launcher and no subscription URL. |
| Ghostty | `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty` | `ghostty +validate-config` | JetBrains Mono Medium, 16, bar cursor, tabs. |
| pip | `~/.config/pip/pip.conf` | `python3 -m pip config debug` | User scope only; one `index-url`. |
| uv | `~/.config/uv/uv.toml` | `uv pip ... --dry-run` | Use a top-level `[[index]]` with `default = true`; do not edit project config. |
| Git identity | `~/.gitconfig` | `git config --global --list --show-origin` | Change only profile-owned keys. |
| GitHub auth | OS keychain via `gh` | `gh auth status` and `gh api user --jq .login` | Never export or commit the token. |
| Clash profile | Clash Verge Rev app/profile storage | A local listener plus domestic/overseas checks | The subscription itself is runtime input, not project data. |

The process-level proxy is intentionally represented by environment variables. Applications that do not honor standard proxy variables are outside this skill's default scope.
