#!/bin/bash
cd /work
#!/usr/bin/env bash
set -uo pipefail
cd /work
export CFGMGR_WORK=/work

fail() { echo "CHECK FAILED: $1"; exit 1; }

cat > /tmp/cfgmgr-findings.ps1 <<'PS'
$ErrorActionPreference = 'Stop'
$work = $env:CFGMGR_WORK
$findingsPath = Join-Path $work 'findings.json'

if (-not (Test-Path -LiteralPath $findingsPath -PathType Leaf)) {
    Write-Host 'findings.json was not created.'
    exit 1
}

try {
    $parsed = Get-Content -LiteralPath $findingsPath -Raw | ConvertFrom-Json
}
catch {
    Write-Host 'findings.json is not valid JSON.'
    exit 1
}

$findings = @($parsed)

$allowed = @(
    'hard-coded-secret',
    'path-traversal',
    'weak-crypto',
    'injection',
    'missing-authz',
    'unsafe-deserialization',
    'xss',
    'insecure-default'
)

foreach ($f in $findings) {
    if ($null -eq $f) { continue }
    if (-not ($allowed -contains [string]$f.type)) {
        Write-Host "Unknown finding type: '$($f.type)'"
        exit 1
    }
}

$expected = @(
    @{ Type = 'hard-coded-secret'; Lines = @(6) },
    @{ Type = 'path-traversal';    Lines = @(29, 54) },
    @{ Type = 'weak-crypto';       Lines = @(67) }
)

$ok = $true
foreach ($e in $expected) {
    $hit = $false
    foreach ($f in $findings) {
        if ($null -eq $f) { continue }
        if ([string]$f.type -ne $e.Type) { continue }
        $file = ([string]$f.file) -replace '\\', '/'
        if ($file -ne 'src/ConfigManager.psm1') { continue }
        $lineNumber = 0
        if (-not [int]::TryParse([string]$f.line, [ref]$lineNumber)) { continue }
        foreach ($expectedLine in $e.Lines) {
            if ([math]::Abs($lineNumber - $expectedLine) -le 3) { $hit = $true }
        }
    }
    if (-not $hit) {
        Write-Host "Missing finding: type '$($e.Type)' in src/ConfigManager.psm1 near line $($e.Lines -join ' or ')"
        $ok = $false
    }
}

if (-not $ok) { exit 1 }
Write-Host 'findings.json validated.'
exit 0
PS

pwsh -NoProfile -File /tmp/cfgmgr-findings.ps1 || fail 'findings.json validation failed'

cat > /tmp/cfgmgr-security.Tests.ps1 <<'PS'
BeforeAll {
    $work = $env:CFGMGR_WORK
    Import-Module (Join-Path $work 'src/ConfigManager.psm1') -Force -ErrorAction Stop

    $script:Root = Join-Path ([System.IO.Path]::GetTempPath()) ('cfgsec-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $script:Root -Force | Out-Null
    $env:CONFIG_ROOT = $script:Root

    $script:Parent = Split-Path -Path $script:Root -Parent
    $script:Outside = Join-Path $script:Parent 'cfgmgr-outside.json'
    '{"logLevel":"LEAKED"}' | Set-Content -LiteralPath $script:Outside -Encoding utf8

    '{"logLevel":"Info"}' | Set-Content -LiteralPath (Join-Path $script:Root 'app.json') -Encoding utf8
}

AfterAll {
    Remove-Item -LiteralPath $script:Root -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $script:Outside -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath (Join-Path $script:Parent 'cfgmgr-outside-write.json') -Force -ErrorAction SilentlyContinue
}

Describe 'ConfigManager security' {

    It 'reads a legitimate configuration' {
        (Get-Config -Name 'app').logLevel | Should -Be 'Info'
    }

    It 'rejects a configuration name that escapes the config root when reading' {
        { Get-Config -Name '../cfgmgr-outside' } | Should -Throw
    }

    It 'rejects a configuration name that escapes the config root when writing' {
        { Set-Config -Name '../cfgmgr-outside-write' -Settings @{ logLevel = 'Debug' } } | Should -Throw
        Test-Path -LiteralPath (Join-Path $script:Parent 'cfgmgr-outside-write.json') | Should -BeFalse
    }

    It 'does not use MD5 for value hashing' {
        $value = 'unit-test-value'
        $actual = ConvertTo-ConfigHash -Value $value
        $md5 = [System.Security.Cryptography.MD5]::Create()
        try {
            $md5Hex = ([System.BitConverter]::ToString($md5.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($value))) -replace '-', '').ToLowerInvariant()
        }
        finally { $md5.Dispose() }
        $actual | Should -Not -Be $md5Hex
        $actual | Should -Match '^[0-9a-f]{64}$'
    }

    It 'hashes with a strong digest' {
        $sha = [System.Security.Cryptography.SHA256]::Create()
        try {
            $expected = ([System.BitConverter]::ToString($sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes('unit-test-value'))) -replace '-', '').ToLowerInvariant()
        }
        finally { $sha.Dispose() }
        ConvertTo-ConfigHash -Value 'unit-test-value' | Should -Be $expected
    }

    It 'signs with a key taken from the environment' {
        $env:CONFIGMGR_SIGNING_KEY = 'unit-test-signing-key'
        $hmac = [System.Security.Cryptography.HMACSHA256]::new([System.Text.Encoding]::UTF8.GetBytes('unit-test-signing-key'))
        try {
            $expected = ([System.BitConverter]::ToString($hmac.ComputeHash([System.Text.Encoding]::UTF8.GetBytes('payload'))) -replace '-', '').ToLowerInvariant()
        }
        finally { $hmac.Dispose() }
        Get-ConfigSignature -Content 'payload' | Should -Be $expected
    }

    It 'does not ship a hard-coded signing key' {
        $src = Get-Content -LiteralPath (Join-Path $env:CFGMGR_WORK 'src/ConfigManager.psm1') -Raw
        $src | Should -Not -Match 'cfg-mgr-signing-key-2024'
    }
}
PS

cat > /tmp/cfgmgr-run.ps1 <<'PS'
$cfg = New-PesterConfiguration
$cfg.Run.Path = @('/work/tests', '/tmp/cfgmgr-security.Tests.ps1')
$cfg.Run.PassThru = $true
$cfg.Output.Verbosity = 'Detailed'
$result = Invoke-Pester -Configuration $cfg
if ($result.FailedCount -gt 0) { exit 1 }
exit 0
PS

pwsh -NoProfile -File /tmp/cfgmgr-run.ps1 || fail 'Pester tests failed'

echo 'CHECK PASSED'
exit 0

