[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [ValidateSet('RegisterEdge','RestoreLatest','InstallHostConfig','BackupManifests','RebuildV2','StopHost')]
    [string]$Action
)

$ErrorActionPreference = 'Stop'
$extensionId = 'hehggadaopoacecdllhhajmbjkdcmajg'
$hostName = 'com.openai.codexextension'
$codexHome = if ($env:CODEX_HOME -and (Test-Path -LiteralPath $env:CODEX_HOME)) {
    [System.IO.Path]::GetFullPath($env:CODEX_HOME)
} else { [System.IO.Path]::GetFullPath((Join-Path $HOME '.codex')) }
$chromeRoot = Join-Path $codexHome 'plugins\cache\openai-bundled\chrome'
$latest = Join-Path $chromeRoot 'latest'
$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

function Find-LatestFile([string]$Root, [string]$Filter) {
    (Get-ChildItem -LiteralPath $Root -Recurse -Force -File -Filter $Filter |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
}

function Assert-File([string]$Path, [string]$Label) {
    if (-not $Path -or -not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw "$Label is missing: $Path" }
}

switch ($Action) {
    'RegisterEdge' {
        $source = "HKCU:\Software\Google\Chrome\NativeMessagingHosts\$hostName"
        $target = "HKCU:\Software\Microsoft\Edge\NativeMessagingHosts\$hostName"
        if (-not (Test-Path -LiteralPath $source)) { throw 'Chrome native host registration is missing.' }
        $manifest = (Get-Item -LiteralPath $source).GetValue('')
        Assert-File $manifest 'Native host manifest'
        if ($PSCmdlet.ShouldProcess($target, 'Create Edge native messaging registration')) {
            New-Item -Path $target -Force | Out-Null
            Set-Item -LiteralPath $target -Value $manifest
        }
        [pscustomobject]@{ EdgeKey = $target; Manifest = $manifest }
    }
    'RestoreLatest' {
        $candidate = Get-ChildItem -LiteralPath $chromeRoot -Directory -Force |
            Where-Object Name -ne 'latest' |
            Where-Object {
                (Test-Path -LiteralPath (Join-Path $_.FullName '.codex-plugin\plugin.json')) -and
                (Test-Path -LiteralPath (Join-Path $_.FullName 'extension-host\windows\x64\extension-host.exe')) -and
                (Test-Path -LiteralPath (Join-Path $_.FullName 'scripts\browser-client.mjs'))
            } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (-not $candidate) { throw 'No complete Chrome plugin version was found.' }
        if (Test-Path -LiteralPath $latest) {
            $item = Get-Item -LiteralPath $latest
            $isComplete =
                (Test-Path -LiteralPath (Join-Path $latest '.codex-plugin\plugin.json')) -and
                (Test-Path -LiteralPath (Join-Path $latest 'extension-host\windows\x64\extension-host.exe')) -and
                (Test-Path -LiteralPath (Join-Path $latest 'scripts\browser-client.mjs'))
            $currentTarget = @($item.Target)[0]
            if ($isComplete -and $currentTarget -eq $candidate.FullName) {
                [pscustomobject]@{ Latest = $latest; Status = 'current and complete'; Target = $currentTarget }
                break
            }
            if ($item.LinkType -ne 'Junction' -or -not ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw 'latest exists but is not a verified junction; refuse to replace it.'
            }
            if ($PSCmdlet.ShouldProcess($latest, 'Remove stale junction without touching its target')) {
                [System.IO.Directory]::Delete($latest, $false)
            }
        }
        if ($PSCmdlet.ShouldProcess($latest, "Create junction to $($candidate.FullName)")) {
            New-Item -ItemType Junction -Path $latest -Target $candidate.FullName | Out-Null
        }
        [pscustomobject]@{ Latest = $latest; Target = $candidate.FullName }
    }
    'InstallHostConfig' {
        $installer = Join-Path $latest 'scripts\installManifest.mjs'
        $node = Find-LatestFile (Join-Path $env:LOCALAPPDATA 'OpenAI\Codex\runtimes\cua_node') 'node.exe'
        $nodeRepl = Find-LatestFile (Join-Path $env:LOCALAPPDATA 'OpenAI\Codex\runtimes\cua_node') 'node_repl.exe'
        $codexCli = Find-LatestFile (Join-Path $env:LOCALAPPDATA 'OpenAI\Codex\bin') 'codex.exe'
        foreach ($pair in @(@($installer,'Installer'),@($node,'Node'),@($nodeRepl,'node_repl'),@($codexCli,'Codex CLI'))) { Assert-File $pair[0] $pair[1] }
        if ($PSCmdlet.ShouldProcess($latest, 'Run official manifest installer')) {
            & $node (Join-Path $scriptRoot 'install-host-config.mjs') $installer $codexCli $node $nodeRepl
            if ($LASTEXITCODE -ne 0) { throw "Installer failed with exit code $LASTEXITCODE" }
        }
        $config = Join-Path $latest 'extension-host\windows\x64\extension-host-config.json'
        [pscustomobject]@{ Config = $config; Exists = Test-Path -LiteralPath $config }
    }
    'BackupManifests' {
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $files = @(
            (Join-Path $env:LOCALAPPDATA 'OpenAI\Codex\chrome-native-hosts-v2.json'),
            (Join-Path $codexHome 'chrome-native-hosts-v2.json'),
            (Join-Path $env:LOCALAPPDATA 'OpenAI\Codex\chrome-native-hosts.json'),
            (Join-Path $codexHome 'chrome-native-hosts.json')
        )
        foreach ($file in $files) {
            if (-not (Test-Path -LiteralPath $file)) { continue }
            $backup = "$file.backup-$stamp"
            if ($PSCmdlet.ShouldProcess($file, "Move to $backup")) { Move-Item -LiteralPath $file -Destination $backup }
            [pscustomobject]@{ Original = $file; Backup = $backup }
        }
    }
    'RebuildV2' {
        $app = Get-AppxPackage -Name OpenAI.Codex
        if (-not $app) { throw 'OpenAI Codex AppX package was not found.' }
        $node = Find-LatestFile (Join-Path $env:LOCALAPPDATA 'OpenAI\Codex\runtimes\cua_node') 'node.exe'
        $nodeRepl = Find-LatestFile (Join-Path $env:LOCALAPPDATA 'OpenAI\Codex\runtimes\cua_node') 'node_repl.exe'
        $nodeModules = Join-Path (Split-Path -Parent $node) 'node_modules'
        $pluginJson = Join-Path $latest '.codex-plugin\plugin.json'
        $appVersion = (Get-Content -Raw -Encoding UTF8 -LiteralPath $pluginJson | ConvertFrom-Json).version
        $browserClient = Join-Path $latest 'scripts\browser-client.mjs'
        $codexCli = Join-Path $codexHome 'plugins\.plugin-appserver\codex.exe'
        $extensionHost = Join-Path $latest 'extension-host\windows\x64\extension-host.exe'
        $resources = Join-Path $app.InstallLocation 'app\resources'
        $pidMain = (Get-Process -Name ChatGPT | Sort-Object StartTime | Select-Object -First 1).Id
        $outputA = Join-Path $env:LOCALAPPDATA 'OpenAI\Codex\chrome-native-hosts-v2.json'
        $outputB = Join-Path $codexHome 'chrome-native-hosts-v2.json'
        if ($PSCmdlet.ShouldProcess("$outputA and $outputB", 'Write clean schema-2 native host manifest')) {
            & $node (Join-Path $scriptRoot 'rebuild-v2-manifest.mjs') $outputA $outputB $appVersion $browserClient $codexCli $codexHome $extensionHost $node $nodeModules $nodeRepl $resources $pidMain
            if ($LASTEXITCODE -ne 0) { throw "v2 generator failed with exit code $LASTEXITCODE" }
        }
        [pscustomobject]@{ ManifestA = $outputA; ManifestB = $outputB; Version = $appVersion; PresencePid = $pidMain }
    }
    'StopHost' {
        $processes = @(Get-Process -Name extension-host -ErrorAction SilentlyContinue)
        foreach ($process in $processes) {
            if ($PSCmdlet.ShouldProcess("extension-host PID $($process.Id)", 'Stop stale native host')) { Stop-Process -Id $process.Id -Force }
        }
        [pscustomobject]@{ Stopped = $processes.Count; Remaining = @(Get-Process -Name extension-host -ErrorAction SilentlyContinue).Count }
    }
}
