#!/usr/bin/env python3
"""Apply the user-scoped, repeatable parts of the personal Mac setup."""

from __future__ import annotations

import argparse
import datetime as dt
import re
import shlex
import shutil
from pathlib import Path
from urllib.parse import urlparse


BEGIN = "# >>> setup-my-mac: {name} >>>"
END = "# <<< setup-my-mac: {name} <<<"


def validate_proxy(value: str) -> str:
    match = re.fullmatch(r"http://(?:127\.0\.0\.1|localhost|\[::1\]):([0-9]{1,5})", value)
    if not match or not 1 <= int(match.group(1)) <= 65535:
        raise ValueError("proxy must be a local HTTP endpoint such as http://127.0.0.1:7897")
    return value


def validate_index(value: str) -> str:
    normalized = value.rstrip("/")
    parsed = urlparse(normalized)
    if (
        parsed.scheme != "https"
        or not parsed.hostname
        or parsed.username
        or parsed.password
        or parsed.query
        or parsed.fragment
        or '"' in normalized
        or any(character.isspace() for character in normalized)
    ):
        raise ValueError("PyPI index must be a plain HTTPS URL without credentials, query, or fragment")
    return normalized


def managed_block(name: str, body: str) -> str:
    return "\n".join((BEGIN.format(name=name), body.rstrip(), END.format(name=name)))


def replace_or_append(existing: str, name: str, block: str) -> str:
    begin = re.escape(BEGIN.format(name=name))
    end = re.escape(END.format(name=name))
    pattern = re.compile(r"(?ms)^" + begin + r"\n.*?^" + end + r"(?:\n|$)")
    if pattern.search(existing):
        return pattern.sub(lambda _: block + "\n", existing, count=1)
    if not existing.strip():
        return block + "\n"
    return existing.rstrip() + "\n\n" + block + "\n"


def backup_path(root: Path, target: Path) -> Path:
    stamp = dt.datetime.now().strftime("%Y%m%d-%H%M%S")
    relative = target.relative_to(root)
    return root / ".setup-my-mac" / "backups" / stamp / relative


def write_managed(
    root: Path,
    target: Path,
    name: str,
    body: str,
    *,
    apply: bool,
    refuse_unmanaged: bool = False,
    mode: int | None = None,
) -> str:
    if target.is_symlink():
        raise RuntimeError("refusing to edit symlink: %s" % target)
    existing = target.read_text(encoding="utf-8") if target.exists() else ""
    marker = BEGIN.format(name=name)
    if refuse_unmanaged and existing.strip() and marker not in existing:
        if apply:
            destination = backup_path(root, target)
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(target, destination)
            if target.name == ".env":
                destination.chmod(0o600)
            print("UNMANAGED BACKUP %s" % destination)
        print("SKIP unmanaged file: %s" % target)
        return "skipped"

    block = managed_block(name, body)
    updated = replace_or_append(existing, name, block)
    if updated == existing:
        print("UNCHANGED %s" % target)
        return "unchanged"
    if not apply:
        print("WOULD WRITE %s" % target)
        return "would-write"

    if existing:
        destination = backup_path(root, target)
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(target, destination)
        if target.name == ".env":
            destination.chmod(0o600)
        print("BACKUP %s" % destination)
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(updated, encoding="utf-8")
    if mode is not None:
        target.chmod(mode)
    print("WROTE %s" % target)
    return "written"


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--proxy-url", required=True, help="local Clash HTTP/mixed proxy")
    parser.add_argument("--pypi-url", required=True, help="selected HTTPS PyPI simple index")
    parser.add_argument("--root", help="alternate home directory, useful for isolated tests")
    parser.add_argument("--font-family", default="JetBrains Mono")
    parser.add_argument("--font-style", default="Medium")
    parser.add_argument("--font-size", type=int, default=16)
    parser.add_argument("--apply", action="store_true", help="write files; otherwise perform a dry run")
    parser.add_argument("--skip-ghostty", action="store_true")
    parser.add_argument("--skip-python", action="store_true")
    return parser


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    try:
        proxy = validate_proxy(args.proxy_url)
        index = validate_index(args.pypi_url)
    except ValueError as exc:
        parser.error(str(exc))

    if args.font_size <= 0 or args.font_size > 200:
        parser.error("--font-size must be between 1 and 200")
    if any(character in args.font_family or character in args.font_style for character in ("\n", "\r", '"')):
        parser.error("font values may not contain newlines or double quotes")

    root = Path(args.root).expanduser().resolve() if args.root else Path.home()
    if root.exists() and not root.is_dir():
        parser.error("--root must be a directory")
    if args.apply:
        root.mkdir(parents=True, exist_ok=True)
    mode = "apply" if args.apply else "dry-run"
    print("setup-my-mac user configuration (%s)" % mode)
    print("proxy: %s" % proxy)
    print("PyPI index: %s" % index)

    no_proxy = "localhost,127.0.0.1,::1"
    path_block = "\n".join(
        [
            'case ":$PATH:" in',
            '  *":$HOME/.local/bin:"*) ;;',
            '  *) export PATH="$HOME/.local/bin:$PATH" ;;',
            "esac",
            "if command -v python3 >/dev/null 2>&1; then",
            '  setup_my_mac_python_base="$(python3 -m site --user-base 2>/dev/null)"',
            '  setup_my_mac_python_bin="$setup_my_mac_python_base/bin"',
            '  if [ -n "$setup_my_mac_python_base" ] && [ -d "$setup_my_mac_python_bin" ]; then',
            '    case ":$PATH:" in',
            '      *":$setup_my_mac_python_bin:"*) ;;',
            '      *) export PATH="$setup_my_mac_python_bin:$PATH" ;;',
            "    esac",
            "  fi",
            "  unset setup_my_mac_python_base setup_my_mac_python_bin",
            "fi",
        ]
    )
    write_managed(root, root / ".zshrc", "user-path", path_block, apply=args.apply)

    shell_block = "\n".join(
        [
            "export HTTP_PROXY=%s" % shlex.quote(proxy),
            "export HTTPS_PROXY=%s" % shlex.quote(proxy),
            "export NO_PROXY=%s" % shlex.quote(no_proxy),
            'export http_proxy="$HTTP_PROXY"',
            'export https_proxy="$HTTPS_PROXY"',
            'export no_proxy="$NO_PROXY"',
        ]
    )
    write_managed(root, root / ".zshrc", "proxy", shell_block, apply=args.apply)

    codex_block = "\n".join(
        [
            'HTTP_PROXY="%s"' % proxy,
            'HTTPS_PROXY="%s"' % proxy,
            'NO_PROXY="%s"' % no_proxy,
        ]
    )
    codex_dir = root / ".codex"
    if args.apply:
        if codex_dir.is_symlink():
            raise RuntimeError("refusing to use symlinked Codex config directory: %s" % codex_dir)
        if not codex_dir.exists():
            codex_dir.mkdir(parents=True, exist_ok=True)
            codex_dir.chmod(0o700)
    write_managed(root, codex_dir / ".env", "codex-proxy", codex_block, apply=args.apply, mode=0o600)

    if not args.skip_ghostty:
        ghostty_block = "\n".join(
            [
                'font-family = "%s"' % args.font_family,
                'font-style = %s' % args.font_style,
                "font-size = %s" % args.font_size,
                "window-inherit-font-size = true",
                "cursor-style = bar",
                "macos-titlebar-style = tabs",
            ]
        )
        ghostty_path = root / "Library/Application Support/com.mitchellh.ghostty/config.ghostty"
        write_managed(root, ghostty_path, "ghostty", ghostty_block, apply=args.apply)

    if not args.skip_python:
        pip_block = "\n".join(["[global]", "index-url = %s" % index, "timeout = 60"])
        write_managed(root, root / ".config/pip/pip.conf", "pip", pip_block, apply=args.apply, refuse_unmanaged=True)

        uv_block = "\n".join(
            [
                "[[index]]",
                'name = "setup-my-mac"',
                'url = "%s"' % index,
                "default = true",
            ]
        )
        write_managed(root, root / ".config/uv/uv.toml", "uv", uv_block, apply=args.apply, refuse_unmanaged=True)

    if not args.apply:
        print("dry-run only; pass --apply after the plan is approved")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
