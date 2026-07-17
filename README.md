# Edge Codex 扩展排障技能

[English](README_EN.md)

这是一个面向 Windows 的 Codex Skill，用于排查和修复 Microsoft Edge 中 ChatGPT/Codex 浏览器扩展无法连接桌面应用的问题。

它主要处理以下现象：

- 扩展一直显示 `Download ChatGPT` 或 `Not connected`
- 出现 `Unable to start ChatGPT`
- 提示缺少 `nodePath` 或 `resourcesPath`
- 提示 `Codex Chrome native host v2 manifest is missing`
- Codex 更新后，扩展原本可用，重启 Edge 又失效
- Edge 缺少 Native Messaging 注册
- `chrome/latest` 链接指向旧版或不完整的插件目录
- `extension-host.exe` 仍在使用旧配置

## 工作方式

技能会先进行只读诊断，再根据实际故障逐层修复：

1. 检查 Edge 扩展、注册表和 Native Messaging manifest。
2. 检查 Codex 插件缓存与 `chrome/latest` 链接。
3. 验证 Node、Codex CLI、browser client、native host 和 `resourcesPath`。
4. 必要时调用插件自带的 manifest 安装器。
5. 备份并重建失效的 v2 manifest。
6. 只重启后台 `extension-host.exe`，不主动关闭可见的 Edge 窗口。

## 安装

在 Codex 中直接发送下面这句话，把地址替换成你的仓库地址：

```text
请从 https://github.com/你的用户名/edge-codex-extension-troubleshooter/tree/main/skills/edge-codex-extension-troubleshooter 安装这个 skill。
```

也可以使用 Codex 自带的 skill installer，从仓库目录安装：

```text
repo: 你的用户名/edge-codex-extension-troubleshooter
path: skills/edge-codex-extension-troubleshooter
```

安装后，在下一轮任务中使用。

## 使用

可以显式调用：

```text
使用 $edge-codex-extension-troubleshooter 排查 Edge 里的 ChatGPT 扩展。
```

也可以直接描述故障：

```text
Edge 里的 ChatGPT 扩展提示 Unable to start ChatGPT，帮我检查并修复。
```

Codex 会先运行只读诊断。在写入注册表、重建配置或停止后台进程前，应遵循当前环境的授权流程。

## 兼容性与限制

- 适用于 Windows 10/11、Microsoft Edge 和 Codex Windows 桌面应用。
- 官方集成名称仍可能显示为 Google Chrome；Edge 支持属于兼容性用法，无法保证每个版本都长期有效。
- 即使 Edge 扩展已经可用，Codex 设置里的 `Google Chrome - 未连接` 仍可能保持红色。这个状态卡针对 Google Chrome，不一定统计 Edge 的兼容连接；应以 Edge 扩展能否正常工作和浏览器控制测试为准。
- 技能不会修改 `C:\Program Files\WindowsApps` 中的文件。
- 脚本不会硬编码用户名、Codex 版本、运行时哈希或安装盘符。
- Codex 或浏览器扩展更新后，目录结构可能变化。遇到未知结构时，应停止写入并重新诊断。

## 仓库结构

```text
skills/edge-codex-extension-troubleshooter/
├── SKILL.md
├── agents/
│   └── openai.yaml
├── references/
│   └── error-map.md
└── scripts/
    ├── diagnose.ps1
    ├── repair.ps1
    ├── install-host-config.mjs
    └── rebuild-v2-manifest.mjs
```

## 上传前检查

- 上传整个仓库目录，不要只上传 `SKILL.md`。
- 保持 `skills/edge-codex-extension-troubleshooter` 这一层目录结构不变。
- 不要上传诊断输出、注册表导出、日志、备份 manifest 或包含用户名的截图。
- 公开发布前，请自行选择并添加合适的开源许可证；本发布包未替作者决定许可证。

## 安全说明

该技能包含能够修改当前用户注册表、插件链接和本地 manifest 的修复脚本。使用前应先查看诊断结果和拟执行动作。建议优先在自己的电脑上测试，确认无误后再用于其他设备。
