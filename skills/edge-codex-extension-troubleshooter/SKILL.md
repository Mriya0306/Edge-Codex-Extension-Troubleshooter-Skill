---
name: edge-codex-extension-troubleshooter
description: Diagnose and repair Windows cases where the ChatGPT/Codex Chrome extension is installed in Microsoft Edge but shows Download ChatGPT, Not connected, Unable to start ChatGPT, "Codex app-server manifest entry is missing required path nodePath/resourcesPath", or "Codex Chrome native host v2 manifest is missing"; also use when Codex Settings → Computer Use → Google Chrome remains disconnected, Native Messaging registration is absent, the bundled chrome/latest cache link is missing or stale after an update, WindowsApps resource paths no longer exist, or extension-host.exe is stale.
---

# Edge Codex Extension Troubleshooter

Repair the connection layer by layer. Treat Edge support as best-effort compatibility: the official integration is named Chrome, but Edge can often use the same extension ID and native host.

## Guardrails

- Start with read-only diagnosis: run `scripts/diagnose.ps1`.
- Never edit files under `C:\Program Files\WindowsApps`.
- Never hardcode a username, plugin version, runtime hash, drive, or Codex package version.
- Back up host manifests by renaming them before rebuilding. Never delete them first.
- Do not terminate visible Edge windows. Check `MainWindowTitle`; stop only `extension-host.exe` or windowless Edge processes after user approval.
- Do not terminate/restart Codex automatically from the active Codex task. Ask the user to exit and reopen it.
- Preserve the Google Chrome registration. Add a separate Microsoft Edge registration.
- Use current on-disk paths and validate every required executable before writing a manifest.
- Do not claim success until the extension popup changes and the Codex setting shows connected or a browser-control smoke test succeeds.

## Workflow

### 1. Diagnose

Run:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/diagnose.ps1
```

Read `references/error-map.md` when mapping the popup message to a repair stage.

Check, in order:

1. Edge extension ID `hehggadaopoacecdllhhajmbjkdcmajg` is installed in the active Edge profile.
2. Chrome native host key exists at `HKCU\Software\Google\Chrome\NativeMessagingHosts\com.openai.codexextension`.
3. Edge native host key exists at `HKCU\Software\Microsoft\Edge\NativeMessagingHosts\com.openai.codexextension`.
4. Both keys point to an existing `com.openai.codexextension.json`.
5. The manifest's `path` exists.
6. `$CODEX_HOME\plugins\cache\openai-bundled\chrome\latest` exists and contains the host, `plugin.json`, and `browser-client.mjs`.
7. `extension-host-config.json` contains existing `nodePath`, `nodeReplPath`, `codexCliPath`, and `browserClientPath`.
8. `chrome-native-hosts-v2.json` exists, uses schema 2, and has at least one entry whose required paths all exist.
9. A stale `extension-host.exe` did not start before the latest repair.

### 2. Apply the smallest matching repair

Use `scripts/repair.ps1 -Action <action>`. Request approval immediately before registry writes, manifest moves/writes, junction creation, or process termination.

#### Download ChatGPT / Not connected

If Edge registration is missing but Chrome registration is valid:

```powershell
scripts/repair.ps1 -Action RegisterEdge
```

If `chrome\latest` is missing, points to an incomplete version, or points to an older version while a newer complete version exists:

```powershell
scripts/repair.ps1 -Action RestoreLatest
```

Restart Edge fully after either repair. If Edge background mode keeps processes alive, stop only windowless Edge processes after confirmation.

#### Missing required path nodePath

This proves Edge launched the native host. Repair runtime configuration:

```powershell
scripts/repair.ps1 -Action InstallHostConfig
scripts/repair.ps1 -Action StopHost
```

Then click **Try again**. If the same message remains, inspect the v2 manifest; do not keep rewriting `extension-host-config.json`.

#### Missing required path resourcesPath

This usually means Windows updated Codex and removed the old WindowsApps package named in the v2 entry. Treat a present but nonexistent path as missing.

1. Run `RestoreLatest` because the same update may leave `latest` pointing to an older incomplete plugin.
2. Back up and rebuild v2 so `resourcesPath` comes from the current `Get-AppxPackage OpenAI.Codex` installation.
3. Stop the old Host and retry.

```powershell
scripts/repair.ps1 -Action RestoreLatest
scripts/repair.ps1 -Action BackupManifests
scripts/repair.ps1 -Action RebuildV2
scripts/repair.ps1 -Action StopHost
```

#### Native host v2 manifest is missing

Back up stale/missing-generation state and create one clean current entry:

```powershell
scripts/repair.ps1 -Action BackupManifests
scripts/repair.ps1 -Action RebuildV2
scripts/repair.ps1 -Action StopHost
```

The v2 entry must use current paths for:

- browser client
- plugin app-server Codex CLI
- Codex home
- extension host
- bundled Node and node modules
- node_repl
- current Codex app resources

### 3. Restart in the safe order

For cache/manifest repairs:

1. Close all Edge windows.
2. Ensure `extension-host.exe` is stopped.
3. Exit Codex completely.
4. Wait about 10 seconds.
5. Open Codex first and wait for initialization.
6. Open Edge.
7. Open the extension and click **Try again** once.

This order avoids Windows file locks while Codex refreshes bundled plugins.

### 4. Verify

Re-run `scripts/diagnose.ps1` and confirm:

- Edge and Chrome registry values point to the same existing native manifest.
- `latest` resolves to a complete plugin version.
- all host-config and v2 paths exist.
- a newly started `extension-host.exe` has a start time after the repair.
- the popup no longer shows the previous layer's error.

If the extension works in Edge but Codex Settings still shows `Google Chrome - Not connected`, do not treat that label alone as a failed repair. The settings card is for the Google Chrome integration and may not count an Edge compatibility session. Confirm that the Edge popup works, `extension-host.exe` is current, and a browser-control smoke test succeeds. Only an actual Google Chrome connection is expected to make the Google Chrome card reliable.

An error changing from Download to `nodePath`, then to missing v2 manifest, is progress through the layers. Continue with the next matching repair; do not undo a lower-layer fix.

## Rollback

- Remove only the Edge key to undo Edge compatibility registration; leave Chrome untouched.
- Remove a manually created `latest` junction only if it was absent before and a backup/record identifies the prior state.
- Restore the newest `.backup-<timestamp>` manifest only after stopping `extension-host.exe`.
- If current Codex updates regenerate valid files, prefer the regenerated files over manual ones.

## Escalation

If all files and registrations validate but the extension remains disconnected, test the extension in Google Chrome. If Chrome also fails, treat it as a Codex Windows browser-backend bug rather than an Edge-only issue. Capture versions, diagnostic output, and the exact popup error for an OpenAI issue or `/feedback` report.
