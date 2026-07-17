# Error map and evidence

## Popup mapping

| Popup or state | Connection reached | Most likely fault | Next action |
|---|---|---|---|
| `Download ChatGPT` | Extension UI only | Native Messaging host not discoverable | Check Edge registry, native manifest, and `latest` |
| Codex setting says `Google Chrome - Not connected` | Codex plugin present | Browser extension/native host handshake absent | Confirm extension profile and native host registration |
| Edge popup works but `Google Chrome - Not connected` remains | Edge compatibility connection works | The Google Chrome status card does not count the Edge session | Verify Edge with a smoke test; do not rewrite valid manifests only to change this label |
| `Unable to start ChatGPT` + missing `nodePath` | Native host launched | Runtime config or selected v2 entry lacks a usable Node path | Install host config; inspect v2 manifest if unchanged |
| `Unable to start ChatGPT` + missing `resourcesPath` | v2 entry selected | Codex auto-updated and the referenced WindowsApps package was removed | Restore current `latest`; rebuild v2 using current AppX resources |
| `Codex Chrome native host v2 manifest is missing` | Native host v2 path active | Both standard v2 manifests are absent | Rebuild one current schema-2 entry |
| Popup says Connected but Codex cannot control tabs | Browser handshake partly works | Backend/runtime/session issue | Start a new task, inspect plugin/backend availability, report if reproducible |

## Standard paths

Resolve `$CODEX_HOME` as `$env:CODEX_HOME` only when it exists; otherwise use `$HOME\.codex`.

- Native host manifest: `%LOCALAPPDATA%\OpenAI\extension\com.openai.codexextension.json`
- Chrome registry: `HKCU\Software\Google\Chrome\NativeMessagingHosts\com.openai.codexextension`
- Edge registry: `HKCU\Software\Microsoft\Edge\NativeMessagingHosts\com.openai.codexextension`
- Plugin cache: `$CODEX_HOME\plugins\cache\openai-bundled\chrome`
- Host config: `...\latest\extension-host\windows\x64\extension-host-config.json`
- v2 manifests:
  - `%LOCALAPPDATA%\OpenAI\Codex\chrome-native-hosts-v2.json`
  - `$CODEX_HOME\chrome-native-hosts-v2.json`

## Required v2 structure

Use schema version 2 at the document and entry levels. A current entry needs:

- `appServerProtocolVersion: 2`
- extension ID `hehggadaopoacecdllhhajmbjkdcmajg`
- native host name `com.openai.codexextension`
- native host protocol version 2
- `paths.browserClientPath`
- `paths.codexCliPath`
- `paths.codexHome`
- `paths.extensionHostPath`
- `paths.nodePath`
- `paths.nodeModuleDirs`
- `paths.nodeReplPath`
- `paths.resourcesPath`
- a current presence PID when Codex is running

Validate every path before writing. Keep one current entry when stale historical entries point to removed runtimes or WindowsApps package versions.

After any Codex update, revalidate both the `latest` junction target and `paths.resourcesPath`. Updates can leave the junction on an older incomplete plugin and remove the old package directory simultaneously.

The Codex settings page currently labels this integration `Google Chrome`. When Microsoft Edge uses the same extension and native host through compatibility registration, successful Edge operation may coexist with a red Google Chrome status. Treat functional Edge control as the stronger signal. Install and connect the extension in Google Chrome only when the Google Chrome card itself must show connected.

## File-lock symptom

On Windows, an active `extension-host.exe` can lock files inside the bundled Chrome plugin cache while Codex refreshes or reinstalls it. The safe order is: close browser, stop host, restart Codex, then reopen browser.

Related public reports:

- `openai/codex#22114`: plugin cache corruption/file lock; close Chrome and Host before restarting Codex.
- `openai/codex#24720`: Edge integration disconnected after a Codex update even though the manifest/cache appeared present.

These issues are evidence of the failure class, not proof that a local machine has the same root cause. Diagnose locally first.
