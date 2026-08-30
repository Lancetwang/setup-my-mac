# setup-my-mac

一个面向个人 macOS 开发环境的 Codex skill。输入 Clash 订阅地址后，指导 Agent 配置 Clash、终端/Codex 进程级代理、Ghostty、Git/gh、pip 和 uv。

这是 Agent 工作流 skill，不是完全无人值守的安装器。Command Line Tools、macOS 权限提示、GitHub OAuth 和 Clash 图形界面导入仍可能需要用户确认。

## 使用

这个仓库暂时作为项目维护，没有注入到其他 agent。使用时让 agent 显式读取：

```text
请按 <clone-dir>/setup-my-mac/SKILL.md 初始化这台 Mac。
Clash 订阅地址是：<你的订阅地址>
```

订阅地址只在运行时使用，不要写入 README、profile、命令历史或 Git 仓库。

## 默认策略

- Clash：官方 Release 优先，校验 SHA-256；仅使用可信回退来源。
- 代理：默认只配置终端和 Codex 进程，不启用 TUN 或 macOS 全局代理。
- Ghostty：JetBrains Mono、Medium、16 号、竖线光标、标签栏。
- Python：测速后选择可用的 PyPI 镜像，配置到用户级 pip/uv。
- Homebrew：可选，不是 Git、pip、uv 或基础配置的前置条件。

## 测试

```bash
cd /path/to/setup-my-mac
./scripts/test.sh
```

测试会检查 skill 元数据、脚本语法、帮助接口、隔离目录下的配置写入、幂等性和 `.codex/.env` 权限，不会修改当前用户配置。

真实的 Clash 订阅导入仍需要一台 macOS、Clash 应用和用户自己的订阅地址。Clash 启动并导入订阅后，可运行：

```bash
./scripts/preflight.sh
./scripts/discover_clash_proxy.sh --check
./scripts/verify.sh --network
```

## 参考

- [Clash Verge Rev Releases](https://github.com/Clash-Verge-rev/clash-verge-rev/releases)
- [Clash Profile/URL Scheme 文档](https://github.com/clash-verge-rev/clash-verge-rev.github.io/blob/main/docs/guide/profile.md)
- [uv 配置文件](https://docs.astral.sh/uv/concepts/configuration-files/)
- [pip 配置](https://pip.pypa.io/en/stable/cli/pip_config/)

## License

MIT
