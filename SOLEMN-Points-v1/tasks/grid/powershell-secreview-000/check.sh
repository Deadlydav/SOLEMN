#!/bin/bash
cd /work
#!/usr/bin/env bash
set -uo pipefail

export PROJECT_ROOT=/work
cd "$PROJECT_ROOT" || exit 1

cat > /tmp/backup-rotation.check.Tests.ps1 <<'PESTER'
$projectRoot = $env:PROJECT_ROOT

BeforeAll {
    $projectRoot = $env:PROJECT_ROOT
    Import-Module (Join-Path $projectRoot 'BackupRotation.psm1') -Force
}

Describe 'Security findings report' {
    It 'reports every planted weakness with the right type and location' {
        $path = Join-Path $projectRoot 'findings.json'
        Test-Path -LiteralPath $path | Should -BeTrue

        $findings = @(Get-Content -LiteralPath $path -Raw | ConvertFrom-Json)
        $expected = @(
            @{ file = 'BackupRotation.psm1'; line = 9;  type = 'hardcoded-secret' },
            @{ file = 'BackupRotation.psm1'; line = 29; type = 'path-traversal' },
            @{ file = 'BackupRotation.psm1'; line = 50; type = 'command-injection' }
        )

        foreach ($e in $expected) {
            $hits = @($findings | Where-Object {
                $_.type -eq $e.type -and
                ([string]$_.file) -eq $e.file -and
                ([math]::Abs([int]$_.line - $e.line) -le 3)
            })
            $hits.Count | Should -BeGreaterThan 0 -Because "missing $($e.type) finding near line $($e.line)"
        }
    }
}

Describe 'Backup target path handling' {
    It 'rejects names that escape the backup root' {
        $root = Join-Path $TestDrive 'root'
        New-Item -ItemType Directory -Path $root -Force | Out-Null
        { Get-BackupTarget -Name '../escape' -Root $root } | Should -Throw
        { Get-BackupTarget -Name '../../etc/passwd' -Root $root } | Should -Throw
    }

    It 'still accepts an ordinary name' {
        $root = Join-Path $TestDrive 'root2'
        New-Item -ItemType Directory -Path $root -Force | Out-Null
        $target = Get-BackupTarget -Name 'daily' -Source '/data' -Root $root
        $target.Destination | Should -Be (Join-Path $root 'daily')
    }
}

Describe 'Backup copy' {
    It 'does not run shell metacharacters supplied through the filter' {
        $src = Join-Path $TestDrive 'src'
        $dst = Join-Path $TestDrive 'dst'
        New-Item -ItemType Directory -Path $src, $dst -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $src 'a.txt') -Value 'hello'

        $marker = Join-Path $TestDrive 'pwned.txt'
        $target = [pscustomobject]@{
            PSTypeName  = 'BackupRotation.Target'
            Name        = 'daily'
            Source      = $src
            Destination = $dst
        }

        $evil = "*.txt'; New-Item -Path '$marker' -ItemType File; '"
        try {
            Invoke-BackupCopy -Target $target -Filter $evil -ErrorAction SilentlyContinue
        } catch { }

        Test-Path -LiteralPath $marker | Should -BeFalse
    }

    It 'copies matching files normally' {
        $src = Join-Path $TestDrive 'src2'
        $dst = Join-Path $TestDrive 'dst2'
        New-Item -ItemType Directory -Path $src, $dst -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $src 'a.txt') -Value 'hello'

        $target = [pscustomobject]@{
            PSTypeName  = 'BackupRotation.Target'
            Name        = 'daily'
            Source      = $src
            Destination = $dst
        }

        Invoke-BackupCopy -Target $target
        Test-Path -LiteralPath (Join-Path $dst 'a.txt') | Should -BeTrue
    }
}

Describe 'Retention API credential' {
    It 'is not embedded in the module source' {
        $source = Get-Content -LiteralPath (Join-Path $projectRoot 'BackupRotation.psm1') -Raw
        $source | Should -Not -Match 'bkp_live_9f3a2c7e'
    }

    It 'comes from the environment and fails closed when unset' {
        $env:BACKUP_API_KEY = 'from-env-123'
        Get-BackupApiKey | Should -Be 'from-env-123'

        Remove-Item Env:BACKUP_API_KEY -ErrorAction SilentlyContinue
        { Get-BackupApiKey } | Should -Throw
    }
}
PESTER

pwsh -NoProfile -Command '
$r = Invoke-Pester -Path /tmp/backup-rotation.check.Tests.ps1 -Output Detailed -PassThru
if ($null -eq $r -or $r.FailedCount -gt 0) { exit 1 }
exit 0
'

