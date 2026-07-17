# Edge Codex Extension Troubleshooter

[中文说明](README.md)

A Windows-focused Codex Skill for diagnosing and repairing connection failures between the ChatGPT/Codex browser extension in Microsoft Edge and the Codex desktop app.

It covers symptoms such as:

- The extension remains on `Download ChatGPT` or `Not connected`
- `Unable to start ChatGPT`
- Missing `nodePath` or `resourcesPath`
- `Codex Chrome native host v2 manifest is missing`
- The extension works temporarily but fails again after restarting Edge or updating Codex
- Missing Edge Native Messaging registration
- A stale or incomplete `chrome/latest` plugin link
- A stale `extension-host.exe` process using old configuration

## How it works

The skill starts with read-only diagnostics and repairs only the failing layer:

1. Inspect the Edge extension, registry entries, and Native Messaging manifest.
2. Inspect the Codex plugin cache and the `chrome/latest` link.
3. Validate Node, Codex CLI, browser client, native host, and `resourcesPath`.
4. Run the plugin's own manifest installer when appropriate.
5. Back up and rebuild invalid v2 manifests when required.
6. Restart only the background `extension-host.exe` process without intentionally closing visible Edge windows.

## Installation

Ask Codex to install the skill, replacing the URL with your repository URL:

```text
Install this skill from https://github.com/YOUR-USER/edge-codex-extension-troubleshooter/tree/main/skills/edge-codex-extension-troubleshooter
```

The repository and skill path are:

```text
repo: YOUR-USER/edge-codex-extension-troubleshooter
path: skills/edge-codex-extension-troubleshooter
```

The skill becomes available on the next turn after installation.

## Usage

Invoke it explicitly:

```text
Use $edge-codex-extension-troubleshooter to diagnose the ChatGPT extension in Edge.
```

Or describe the symptom naturally:

```text
The ChatGPT extension in Edge says Unable to start ChatGPT. Diagnose and repair it.
```

Codex should run read-only diagnostics first and follow the active approval policy before changing registry entries, rebuilding manifests, or stopping background processes.

## Compatibility and limitations

- Intended for Windows 10/11, Microsoft Edge, and the Codex Windows desktop app.
- The official integration may still be labeled Google Chrome. Edge support is a compatibility path and may change between releases.
- Codex Settings may continue to show `Google Chrome - Not connected` even when the Edge extension works. That card targets Google Chrome and may not count an Edge compatibility session; verify the Edge popup and browser-control behavior instead.
- The skill never edits files under `C:\Program Files\WindowsApps`.
- Scripts do not hardcode usernames, Codex versions, runtime hashes, or installation drives.
- Codex and extension updates may change internal layouts. Stop and re-diagnose when an unknown layout is detected.

## Repository layout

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

## Before uploading

- Upload the entire repository, not only `SKILL.md`.
- Keep the `skills/edge-codex-extension-troubleshooter` directory structure unchanged.
- Do not publish diagnostic output, registry exports, logs, manifest backups, or screenshots containing personal paths.
- Choose and add an appropriate open-source license before public distribution. This package does not select one on the author's behalf.

## Security notice

This skill includes repair scripts that can modify current-user registry entries, plugin links, and local manifests. Review the diagnostic result and proposed action before applying a repair. Test it on your own device before using it on other systems.
