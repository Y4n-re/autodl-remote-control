[CmdletBinding()]
param(
    [ValidateSet("setup", "show", "test", "connect", "run", "push", "pull", "codex")]
    [string]$Action = "connect",
    [string]$SshCommand,
    [string]$KeyPath,
    [ValidatePattern("^[A-Za-z0-9._-]+$")]
    [string]$Alias = "autodl-codex",
    [ValidatePattern("^/[A-Za-z0-9._/-]+$")]
    [string]$RemoteDir = "/root/autodl-tmp/codex-workspace",
    [string]$LocalPath,
    [ValidatePattern("^/[A-Za-z0-9._/-]+$")]
    [string]$RemotePath,
    [string]$Command,
    [string]$ConfigPath = (Join-Path (Get-Location).Path "autodl.config.json"),
    [switch]$WriteSshConfig
)

$ErrorActionPreference = "Stop"

function Split-CommandLine {
    param([Parameter(Mandatory = $true)][string]$Text)

    $tokens = [System.Collections.Generic.List[string]]::new()
    $current = [System.Text.StringBuilder]::new()
    $quote = $null

    foreach ($char in $Text.ToCharArray()) {
        if ($quote) {
            if ($char -eq $quote) { $quote = $null } else { [void]$current.Append($char) }
            continue
        }
        if ($char -eq '"' -or $char -eq "'") { $quote = $char; continue }
        if ([char]::IsWhiteSpace($char)) {
            if ($current.Length -gt 0) { $tokens.Add($current.ToString()); [void]$current.Clear() }
            continue
        }
        [void]$current.Append($char)
    }

    if ($quote) { throw "SshCommand contains an unclosed quote." }
    if ($current.Length -gt 0) { $tokens.Add($current.ToString()) }
    return $tokens.ToArray()
}

function Parse-AutoDlSshCommand {
    param([Parameter(Mandatory = $true)][string]$Text)

    $tokens = Split-CommandLine $Text
    if ($tokens.Count -eq 0 -or $tokens[0] -ne "ssh") {
        throw "SshCommand must look like: ssh -p 48332 root@region-3.autodl.com"
    }

    $port = $null
    $userHost = $null
    for ($index = 1; $index -lt $tokens.Count; $index++) {
        $token = $tokens[$index]
        if ($token -eq "-p" -and $index + 1 -lt $tokens.Count) {
            $port = $tokens[++$index]
            continue
        }
        if ($token -match "^-p(\d+)$") { $port = $Matches[1]; continue }
        if ($token -match "^[A-Za-z0-9._-]+@[A-Za-z0-9.-]+$") { $userHost = $token }
    }

    $portNumber = 0
    if (-not [int]::TryParse($port, [ref]$portNumber) -or $portNumber -lt 1 -or $portNumber -gt 65535) {
        throw "Could not find a valid SSH port (1-65535)."
    }
    if (-not $userHost) { throw "Could not find user@host in SSH command." }
    $parts = $userHost.Split("@", 2)
    return [PSCustomObject]@{ User = $parts[0]; Host = $parts[1]; Port = $portNumber }
}

function Read-Config {
    if (-not (Test-Path -LiteralPath $ConfigPath -PathType Leaf)) { throw "Config not found. Run setup first." }
    return Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
}

function Save-Config {
    param([Parameter(Mandatory = $true)][object]$Config)
    $parent = Split-Path -Parent $ConfigPath
    if ($parent -and -not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent | Out-Null }
    $Config | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $ConfigPath -Encoding UTF8
}

function Quote-Sh {
    param([Parameter(Mandatory = $true)][string]$Value)
    return "'" + $Value.Replace("'", "'\''") + "'"
}

function Get-SshArgs {
    param([Parameter(Mandatory = $true)][object]$Config)
    return @(
        "-i", $Config.KeyPath, "-p", $Config.Port,
        "-o", "ConnectTimeout=15", "-o", "ServerAliveInterval=30",
        "-o", "ServerAliveCountMax=3", "-o", "StrictHostKeyChecking=accept-new",
        "$($Config.User)@$($Config.Host)"
    )
}

function Get-ScpArgs {
    param([Parameter(Mandatory = $true)][object]$Config)
    return @(
        "-i", $Config.KeyPath, "-P", $Config.Port,
        "-o", "ConnectTimeout=15", "-o", "StrictHostKeyChecking=accept-new"
    )
}

function Assert-NativeSuccess {
    param([Parameter(Mandatory = $true)][string]$Operation)
    if ($LASTEXITCODE -ne 0) { throw "$Operation failed with exit code $LASTEXITCODE." }
}

function Invoke-Remote {
    param(
        [Parameter(Mandatory = $true)][object]$Config,
        [Parameter(Mandatory = $true)][string]$RemoteCommand,
        [switch]$Interactive
    )
    $sshArgs = Get-SshArgs $Config
    if ($Interactive) { & ssh @sshArgs "-t" $RemoteCommand } else { & ssh @sshArgs $RemoteCommand }
    Assert-NativeSuccess "ssh"
}

function Resolve-LocalProjectPath {
    param([Parameter(Mandatory = $true)][object]$Config)
    $candidate = if ($LocalPath) { $LocalPath } else { $Config.LocalPath }
    if (-not $candidate) { throw "LocalPath is missing from both the command and config." }
    return (Resolve-Path -LiteralPath $candidate).Path
}

function Write-SshConfigEntry {
    param([Parameter(Mandatory = $true)][object]$Config)
    $sshDir = Join-Path $HOME ".ssh"
    $sshConfig = Join-Path $sshDir "config"
    New-Item -ItemType Directory -Path $sshDir -Force | Out-Null
    $begin = "# BEGIN $($Config.Alias)"
    $end = "# END $($Config.Alias)"
    $entry = @"
$begin
Host $($Config.Alias)
  HostName $($Config.Host)
  User $($Config.User)
  Port $($Config.Port)
  IdentityFile $($Config.KeyPath)
  ServerAliveInterval 30
  ServerAliveCountMax 3
  StrictHostKeyChecking accept-new
$end
"@
    $old = if (Test-Path -LiteralPath $sshConfig) { Get-Content -LiteralPath $sshConfig -Raw } else { "" }
    $pattern = "(?ms)^# BEGIN $([regex]::Escape($Config.Alias)).*?^# END $([regex]::Escape($Config.Alias))\r?\n?"
    if ($old -match $pattern) {
        $new = [regex]::Replace($old, $pattern, $entry + [Environment]::NewLine)
    } else {
        $prefix = if ($old) { $old.TrimEnd() + [Environment]::NewLine + [Environment]::NewLine } else { "" }
        $new = $prefix + $entry + [Environment]::NewLine
    }
    Set-Content -LiteralPath $sshConfig -Value $new -Encoding UTF8
    Write-Host "SSH config updated: $sshConfig"
}

if ($MyInvocation.InvocationName -eq '.') { return }

switch ($Action) {
    "setup" {
        if (-not $SshCommand) { throw "Missing -SshCommand." }
        if (-not $KeyPath) { throw "Missing -KeyPath." }
        $parsed = Parse-AutoDlSshCommand $SshCommand
        $resolvedKey = (Resolve-Path -LiteralPath $KeyPath).Path
        $resolvedLocal = (Resolve-Path -LiteralPath $(if ($LocalPath) { $LocalPath } else { (Get-Location).Path })).Path
        $config = [PSCustomObject]@{
            Alias = $Alias; User = $parsed.User; Host = $parsed.Host; Port = $parsed.Port
            KeyPath = $resolvedKey; RemoteDir = $RemoteDir; LocalPath = $resolvedLocal
        }
        Save-Config $config
        if ($WriteSshConfig) { Write-SshConfigEntry $config }
        Write-Host "Saved project-local config: $ConfigPath"
    }
    "show" {
        $config = Read-Config
        $safe = $config.PSObject.Copy()
        $safe.KeyPath = "<redacted>\$(Split-Path -Leaf $config.KeyPath)"
        $safe | ConvertTo-Json -Depth 5
    }
    "test" {
        $config = Read-Config
        $dir = Quote-Sh $config.RemoteDir
        Invoke-Remote $config "echo connected && hostname && test -d $dir && echo remote_dir_ok && (nvidia-smi --query-gpu=name,memory.total --format=csv,noheader || echo gpu_unavailable) && (python --version || python3 --version || echo python_unavailable)"
    }
    "connect" {
        $config = Read-Config
        $dir = Quote-Sh $config.RemoteDir
        Invoke-Remote $config "mkdir -p $dir && cd $dir && exec bash -l" -Interactive
    }
    "run" {
        if (-not $Command) { throw "Missing -Command." }
        $config = Read-Config
        $dir = Quote-Sh $config.RemoteDir
        Invoke-Remote $config "mkdir -p $dir && cd $dir && $Command"
    }
    "push" {
        $config = Read-Config
        $source = Resolve-LocalProjectPath $config
        $dir = Quote-Sh $config.RemoteDir
        Invoke-Remote $config "mkdir -p $dir"
        $scpArgs = Get-ScpArgs $config
        $target = "$($config.User)@$($config.Host):$($config.RemoteDir)/"
        $skip = @(".git", "__pycache__", "autodl.config.json")
        Get-ChildItem -Force -LiteralPath $source | Where-Object { $skip -notcontains $_.Name } | ForEach-Object {
            Write-Host "Uploading $($_.Name)"
            & scp @scpArgs "-r" $_.FullName $target
            Assert-NativeSuccess "scp upload of $($_.Name)"
        }
    }
    "pull" {
        if (-not $RemotePath) { throw "Missing -RemotePath." }
        $config = Read-Config
        $destination = Resolve-LocalProjectPath $config
        $scpArgs = Get-ScpArgs $config
        & scp @scpArgs "-r" "$($config.User)@$($config.Host):$RemotePath" $destination
        Assert-NativeSuccess "scp download"
    }
    "codex" {
        $config = Read-Config
        $dir = Quote-Sh $config.RemoteDir
        $remote = "mkdir -p $dir && cd $dir && if command -v codex >/dev/null 2>&1; then codex; else echo 'codex command not found; install it remotely or use local run/push/connect.'; exit 127; fi"
        Invoke-Remote $config $remote -Interactive
    }
}

