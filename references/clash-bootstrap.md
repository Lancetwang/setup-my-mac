# Clash bootstrap policy

## Download order

1. Detect `uname -m` and macOS version, then select the matching macOS asset from the [official Clash Verge Rev releases](https://github.com/Clash-Verge-rev/clash-verge-rev/releases).
2. Prefer a release asset linked by the official project. Verify its SHA-256 against the release metadata before opening or copying the app.
3. If GitHub is unreachable before a proxy exists, use only an exact, checksum-verified copy from an allowlisted mirror documented by the project or a cache controlled by the user. A mirror may accelerate delivery; it must not change the binary or become a new trust root.
4. If all trusted sources fail, stop. Do not substitute an arbitrary GitHub proxy, an unverified DMG, or a random third-party installer.

Do not pin a release number in the skill. Resolve the current compatible release at run time, while recording the selected version and checksum in the run report. A future maintainer can add a pinned manifest when reproducibility is more important than automatic updates.

## Install and import

- Reuse an existing Clash Verge Rev installation when present; otherwise install the verified `.app` into `/Applications` only after the user approves the normal macOS prompt.
- Launch the app and import the user-supplied subscription through the app UI or the project's documented [profile/URL-scheme flow](https://github.com/clash-verge-rev/clash-verge-rev.github.io/blob/main/docs/guide/profile.md). Never put the URL in a command-line argument, shell history, log, screenshot, or repository file.
- Wait for the profile to become active. Discover `mixed-port`, `http-port`, or the running local proxy endpoint after import. Do not hardcode a remembered port.
- Set Rule mode, keep `allow-lan` false, and leave TUN/system-wide interception disabled unless the user explicitly changes the profile. The normal output of this skill is terminal and Codex process proxying.

## Optional Homebrew path

Homebrew is not required for this workflow. If the user profile explicitly enables it, use the [TUNA Homebrew instructions](https://mirrors.tuna.tsinghua.edu.cn/help/homebrew/) or [USTC instructions](https://mirrors.ustc.edu.cn/help/brew.git.html) only for the installer process, then unset the `HOMEBREW_*` variables. Once Clash is working, prefer the local proxy for later downloads. Do not leave a China-only Homebrew mirror as the permanent global configuration unless the user asks for that policy.

## Failure handling

Record only non-sensitive facts: architecture, app version, selected asset name, checksum result, detected local port, and the failed stage. Redact the subscription URL and all credentials. If import succeeds but no local listener appears, do not write proxy variables; report that Clash needs attention first.
