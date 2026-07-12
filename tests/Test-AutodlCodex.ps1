$ErrorActionPreference = "Stop"
$scriptPath = Join-Path $PSScriptRoot "..\scripts\autodl_codex.ps1"
. $scriptPath

$passed = 0
function Assert-Equal {
    param($Expected, $Actual, [string]$Name)
    if ($Expected -ne $Actual) { throw "$Name failed: expected '$Expected', got '$Actual'." }
    $script:passed++
}

function Assert-Throws {
    param([scriptblock]$Script, [string]$Name)
    try { & $Script; throw "$Name failed: expected an exception." } catch {
        if ($_.Exception.Message -like "$Name failed:*") { throw }
    }
    $script:passed++
}

$parsed = Parse-AutoDlSshCommand "ssh -p 48332 root@region-3.autodl.com"
Assert-Equal "root" $parsed.User "parse user"
Assert-Equal "region-3.autodl.com" $parsed.Host "parse host"
Assert-Equal 48332 $parsed.Port "parse separated port"

$compact = Parse-AutoDlSshCommand "ssh -p48333 root@region-3.autodl.com"
Assert-Equal 48333 $compact.Port "parse compact port"
Assert-Throws { Parse-AutoDlSshCommand "ssh -p 70000 root@region-3.autodl.com" } "invalid port"
Assert-Throws { Split-CommandLine "ssh -p 22 'root@example.com" } "unclosed quote"
Assert-Equal "'/root/a'\''b'" (Quote-Sh "/root/a'b") "shell quote"

$astTokens = $null
$astErrors = $null
[System.Management.Automation.Language.Parser]::ParseFile($scriptPath, [ref]$astTokens, [ref]$astErrors) | Out-Null
Assert-Equal 0 $astErrors.Count "PowerShell parser"

Write-Host "PASS: $passed assertions"

