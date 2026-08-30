---
name: setup-my-mac
description: Initialize a personal macOS development environment from a user-provided Clash subscription URL, including Clash, scoped proxies, Ghostty, Git/gh, pip, and uv.
---

# setup-my-mac

Use this skill only when the user asks to initialize, rebuild, or repair this personal Mac setup. The normal input is one Clash subscription URL plus the profile in `config/profile.toml`. Resolve all relative paths from this skill directory, not from the current shell directory.

The subscription URL is sensitive configuration. Never print it, put it in shell history, commit it, write it to logs, or store it in `state.json`; pass it only through a hidden prompt, a short-lived protected file, or the Clash UI. Do not put GitHub tokens or passwords in this project either.

## Defaults

- macOS, with the existing architecture detected at runtime.
- Clash Verge Rev in Rule mode, `allow-lan: false`, and TUN disabled unless the user explicitly asks for otherwise.
- Proxy scope is terminal and the Codex process only. Do not enable the macOS-wide system proxy by default.
- Ghostty uses JetBrains Mono, Medium, size 16, a bar cursor, and a visible tab bar. `window-inherit-font-size` preserves a changed size across new windows; Ghostty does not automatically scale text with window pixel dimensions.
- pip and uv use one measured, working PyPI mirror at user scope. Do not add `trusted-host`, a second index, or a pip/uv-specific proxy.
- Homebrew is optional, not a prerequisite for Git, pip, uv, gh, or the basic configuration. If it is needed, use only a temporary mirror environment during installation and do not persist `HOMEBREW_*` variables.

## Workflow

1. Run `scripts/preflight.sh`. Detect macOS architecture, Command Line Tools, existing Clash/Ghostty/gh/uv, and writable user directories. If Command Line Tools are missing, start the normal macOS installer and pause for the user to finish it; do not install full Xcode just for Git.
2. Bootstrap Clash before testing overseas endpoints. Follow [references/clash-bootstrap.md](references/clash-bootstrap.md): prefer the official Clash Verge Rev release, verify the exact asset checksum, and use only a checksum-verified cache controlled by the user as fallback. Import the subscription through the Clash UI or its documented URL scheme without exposing the URL.
3. Wait until Clash has loaded the profile, then discover its actual local HTTP/mixed port from the running app/configuration. Never assume `7890`, `7897`, or another remembered port. Keep the local listener bound to loopback.
4. Run `scripts/configure_user.py` with the discovered local proxy and selected PyPI URL. It writes managed blocks only to the user-level files: `~/.zshrc` (proxy and user-installed CLI paths), `~/.codex/.env` (mode 600), Ghostty's user config, `~/.config/pip/pip.conf`, and `~/.config/uv/uv.toml`. It creates timestamped backups before changing existing files and is dry-run by default.
5. Configure Git and GitHub CLI without copying credentials into the project. Prefer `gh auth status`; if needed, pause for `gh auth login --web --git-protocol https`, then run `gh auth setup-git`. Derive a GitHub no-reply email from the authenticated account when the profile requests it, and set only the Git keys named in the profile.
6. Use `scripts/probe_pypi.py` with `probe_rounds` from the profile. Select reliability first, then median latency among sources meeting the reliability threshold. Write only the selected public index URL to pip and uv. Do not replace a working user configuration silently when an unmanaged file already exists; back it up and report the choice.
7. Install missing user-facing tools from official releases or the configured package manager, then run `scripts/verify.sh`. Test one domestic endpoint, one overseas endpoint, `gh api user`, a Git read operation, pip resolution, uv resolution, and Ghostty config validation. Do not print tokens or the subscription URL in the report.

Run the workflow in two phases when applying changes: show a short plan first, then apply. It is fine to proceed with the profile defaults without asking extra preference questions. Pause only for unavoidable macOS permission/UI steps, GitHub OAuth, an admin password, or a real ambiguity that changes scope.

## Safety and repeatability

- Use the managed markers `setup-my-mac` when editing shell/application files; preserve unrelated user content.
- Keep changes user-scoped wherever possible. Never write system-wide pip configuration, modify project `pyproject.toml` files, enable TUN, or install a persistent shell proxy for a remote host.
- If a file is already configured outside a managed block, do not guess how to merge it. Back it up, report it, and make the smallest safe change or ask the user.
- A restart of Ghostty/Codex may be required for new environment variables. Do not create a wrapper launcher for Codex.
- If Clash cannot be downloaded through the official release or a checksum-verified cache controlled by the user, stop and explain the blocker; do not use an arbitrary GitHub proxy or an unverified binary.

The project profile is [config/profile.toml](config/profile.toml). Read [references/tool-matrix.md](references/tool-matrix.md) only when deciding where a setting belongs, and read [references/clash-bootstrap.md](references/clash-bootstrap.md) when installing or importing Clash.
