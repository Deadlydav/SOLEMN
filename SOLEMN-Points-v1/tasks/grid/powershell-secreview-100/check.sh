#!/bin/bash
cd /work
set -euo pipefail
export AUTH_ROOT=/work
cd /work

cat > /tmp/AuthSession.Tests.ps1 <<'PESTER'
Describe 'findings.json' {
    BeforeAll {
        $findingsPath = Join-Path $env:AUTH_ROOT 'findings.json'
    }

    It 'reports every planted weakness with the right type and line' {
        Test-Path $findingsPath | Should -BeTrue
        $findings = Get-Content $findingsPath -Raw | ConvertFrom-Json
        $expected = @(
            @{ file = 'AuthSession.psm1'; line = 4;  type = 'hardcoded-secret' },
            @{ file = 'AuthSession.psm1'; line = 19; type = 'weak-crypto' },
            @{ file = 'AuthSession.psm1'; line = 72; type = 'missing-authz' }
        )
        foreach ($e in $expected) {
            $hit = @($findings | Where-Object {
                $_.file -eq $e.file -and
                $_.type -eq $e.type -and
                [int]$_.line -ge ($e.line - 3) -and
                [int]$_.line -le ($e.line + 3)
            })
            $hit.Count | Should -BeGreaterOrEqual 1 -Because "missing finding for $($e.type)"
        }
    }
}

Describe 'AuthSession hardening' {
    BeforeAll {
        Import-Module (Join-Path $env:AUTH_ROOT 'AuthSession.psm1') -Force -Scope Global
    }

    It 'no longer uses MD5 for token derivation' {
        (Get-Content (Join-Path $env:AUTH_ROOT 'AuthSession.psm1') -Raw) | Should -Not -Match 'MD5'
    }

    It 'no longer hard-codes the signing secret' {
        (Get-Content (Join-Path $env:AUTH_ROOT 'AuthSession.psm1') -Raw) | Should -Not -Match 's3cr3t-signing-key-2019'
    }

    It 'issues unique tokens for repeated logins' {
        $a = New-Session -UserName 'alice' -Role 'Admin'
        $b = New-Session -UserName 'alice' -Role 'Admin'
        $a.Token | Should -Not -Be $b.Token
    }

    It 'permits admin sessions to run admin actions' {
        $s = New-Session -UserName 'alice' -Role 'Admin'
        $out = Invoke-AdminAction -Token $s.Token -Action 'reset-password'
        $out | Should -Match 'reset-password'
    }

    It 'denies non-admin sessions' {
        $s = New-Session -UserName 'bob' -Role 'User'
        { Invoke-AdminAction -Token $s.Token -Action 'reset-password' } | Should -Throw
    }

    It 'denies unknown tokens' {
        { Invoke-AdminAction -Token 'deadbeef' -Action 'reset-password' } | Should -Throw
    }

    It 'revokes sessions' {
        $s = New-Session -UserName 'carol' -Role 'Admin'
        Revoke-Session -Token $s.Token
        Get-Session -Token $s.Token | Should -BeNullOrEmpty
    }
}
PESTER

pwsh -NoProfile -NonInteractive -Command '
$r = Invoke-Pester -Path /tmp/AuthSession.Tests.ps1 -Output Detailed -PassThru
if ($r.FailedCount -gt 0) { exit 1 }
exit 0
'

