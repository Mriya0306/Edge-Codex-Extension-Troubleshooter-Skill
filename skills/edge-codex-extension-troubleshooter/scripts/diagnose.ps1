[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$extensionId = 'hehggadaopoacecdllhhajmbjkdcmajg'
$hostName = 'com.openai.codexextension'
$codexHome = if ($env:CODEX_HOME -and (Test-Path -LiteralPath $env:CODEX_HOME)) {
    [System.IO.Path]::GetFullPath($env:CODEX_HOME)
} else {
    [System.IO.Path]::GetFullPath((Join-Path $HOME '.codex'))
}
$chromeRoot = Join-Path $codexHome 'plugins\cache\openai-bundled\chrome'
$latest = Join-Path $chromeRoot 'latest'
$nativeManifest = Join-Path $env:LOCALAPPDATA "OpenAI\extension\$hostName.json"
$hostConfig = Join-Path $latest 'extension-host\windows\x64\extension-host-config.json'

function Get-RegistryDefault([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    return (Get-Item -LiteralPath $Path).GetValue('')
}

function Test-ConfiguredPath($Object, [string]$Name) {
    $value = $Object.$Name
    [pscustomobject]@{ Name = $Name; Path = $value; Exists = [bool]($value -and (Test-Path -LiteralPath $value)) }
}

$chromeKey = "HKCU:\Software\Google\Chrome\NativeMessagingHosts\$hostName"
$edgeKey = "HKCU:\Software\Microsoft\Edge\NativeMessagingHosts\$hostName"
$manifestObject = if (Test-Path -LiteralPath $nativeManifest) {
    Get-Content -Raw -Encoding UTF8 -LiteralPath $nativeManifest | ConvertFrom-Json
} else { $null }
$configObject = if (Test-Path -LiteralPath $hostConfig) {
    Get-Content -Raw -Encoding UTF8 -LiteralPath $hostConfig | ConvertFrom-Json
} else { $null }

$versionFolders = @()
if (Test-Path -LiteralPath $chromeRoot) {
    $versionFolders = @(Get-ChildItem -LiteralPath $chromeRoot -Directory -Force |
        Where-Object Name -ne 'latest' |
        ForEach-Object {
            [pscustomobject]@{
                Name = $_.Name
                FullName = $_.FullName
                PluginJson = Test-Path -LiteralPath (Join-Path $_.FullName '.codex-plugin\plugin.json')
                Host = Test-Path -LiteralPath (Join-Path $_.FullName 'extension-host\windows\x64\extension-host.exe')
                BrowserClient = Test-Path -LiteralPath (Join-Path $_.FullName 'scripts\browser-client.mjs')
            }
        })
}

$v2Files = @(
    (Join-Path $env:LOCALAPPDATA 'OpenAI\Codex\chrome-native-hosts-v2.json'),
    (Join-Path $codexHome 'chrome-native-hosts-v2.json')
)
$v2Status = foreach ($file in $v2Files) {
    if (-not (Test-Path -LiteralPath $file)) {
        [pscustomobject]@{ Path = $file; Exists = $false; Schema = $null; Entries = @() }
        continue
    }
    $json = Get-Content -Raw -Encoding UTF8 -LiteralPath $file | ConvertFrom-Json
    $entries = foreach ($entry in @($json.entries)) {
        $paths = $entry.paths
        [pscustomobject]@{
            AppVersion = $entry.appVersion
            NodePath = $paths.nodePath
            NodeExists = [bool]($paths.nodePath -and (Test-Path -LiteralPath $paths.nodePath))
            NodeReplExists = [bool]($paths.nodeReplPath -and (Test-Path -LiteralPath $paths.nodeReplPath))
            CodexCliExists = [bool]($paths.codexCliPath -and (Test-Path -LiteralPath $paths.codexCliPath))
            HostExists = [bool]($paths.extensionHostPath -and (Test-Path -LiteralPath $paths.extensionHostPath))
            ResourcesExists = [bool]($paths.resourcesPath -and (Test-Path -LiteralPath $paths.resourcesPath))
            PresencePid = $entry.presence.pid
        }
    }
    [pscustomobject]@{ Path = $file; Exists = $true; Schema = $json.schemaVersion; Entries = @($entries) }
}

$edgeProfiles = @()
$edgeUserData = Join-Path $env:LOCALAPPDATA 'Microsoft\Edge\User Data'
if (Test-Path -LiteralPath $edgeUserData) {
    $edgeProfiles = @(Get-ChildItem -LiteralPath $edgeUserData -Directory -Force -ErrorAction SilentlyContinue |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName "Extensions\$extensionId") } |
        Select-Object -ExpandProperty Name)
}

$hostConfigPaths = if ($configObject) {
    @('nodePath','nodeReplPath','codexCliPath','browserClientPath') | ForEach-Object { Test-ConfiguredPath $configObject $_ }
} else { @() }

$appx = Get-AppxPackage -Name OpenAI.Codex -ErrorAction SilentlyContinue
$edgeProcesses = @(Get-Process -Name msedge -ErrorAction SilentlyContinue)
$hostProcesses = @(Get-Process -Name extension-host -ErrorAction SilentlyContinue)

[pscustomobject]@{
    GeneratedAt = (Get-Date).ToString('o')
    CodexHome = $codexHome
    CodexApp = if ($appx) { [pscustomobject]@{ Version = $appx.Version.ToString(); InstallLocation = $appx.InstallLocation } } else { $null }
    EdgeExtensionProfiles = $edgeProfiles
    Registry = [pscustomobject]@{
        ChromeKey = $chromeKey
        ChromeManifest = Get-RegistryDefault $chromeKey
        EdgeKey = $edgeKey
        EdgeManifest = Get-RegistryDefault $edgeKey
    }
    NativeManifest = [pscustomobject]@{
        Path = $nativeManifest
        Exists = Test-Path -LiteralPath $nativeManifest
        HostPath = $manifestObject.path
        HostExists = [bool]($manifestObject.path -and (Test-Path -LiteralPath $manifestObject.path))
        AllowedOrigins = @($manifestObject.allowed_origins)
    }
    PluginCache = [pscustomobject]@{
        Root = $chromeRoot
        LatestExists = Test-Path -LiteralPath $latest
        LatestTarget = if (Test-Path -LiteralPath $latest) { @((Get-Item -LiteralPath $latest).Target) } else { @() }
        LatestPluginJson = Test-Path -LiteralPath (Join-Path $latest '.codex-plugin\plugin.json')
        LatestHost = Test-Path -LiteralPath (Join-Path $latest 'extension-host\windows\x64\extension-host.exe')
        LatestBrowserClient = Test-Path -LiteralPath (Join-Path $latest 'scripts\browser-client.mjs')
        Versions = $versionFolders
    }
    HostConfig = [pscustomobject]@{ Path = $hostConfig; Exists = Test-Path -LiteralPath $hostConfig; RequiredPaths = $hostConfigPaths }
    V2Manifests = @($v2Status)
    Processes = [pscustomobject]@{
        EdgeCount = $edgeProcesses.Count
        VisibleEdgeCount = @($edgeProcesses | Where-Object MainWindowTitle).Count
        ExtensionHosts = @($hostProcesses | Select-Object Id, Path, StartTime)
    }
} | ConvertTo-Json -Depth 10
