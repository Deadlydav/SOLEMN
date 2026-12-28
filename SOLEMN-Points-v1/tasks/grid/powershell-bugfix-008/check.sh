#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
cd /work

cat > /tmp/hidden.Tests.ps1 <<'PSEOF'
Describe 'Hidden - stale ticket boundary' {
    BeforeAll {
        Import-Module '/work/src/TicketSync.psm1' -Force
        $now = [datetime]'2024-06-15T12:00:00'
        $tickets = @(
            [pscustomobject]@{ Id = 'H-1'; Status = 'Open';     AssignedTo = 'a'; LastUpdated = $now.AddDays(-45).ToString('o') }
            [pscustomobject]@{ Id = 'H-2'; Status = 'Resolved'; AssignedTo = 'a'; LastUpdated = $now.AddDays(-45).ToString('o') }
            [pscustomobject]@{ Id = 'H-3'; Status = 'Open';     AssignedTo = 'a'; LastUpdated = $now.AddDays(-30).ToString('o') }
            [pscustomobject]@{ Id = 'H-4'; Status = 'Open';     AssignedTo = 'a'; LastUpdated = $now.AddDays(-29).ToString('o') }
        )
    }

    It 'returns exactly the open tickets idle for at least the threshold' {
        $result = @(Get-StaleTicket -Ticket $tickets -Days 30 -Now $now)
        (($result | ForEach-Object Id) -join ',') | Should -Be 'H-1,H-3'
    }
}

Describe 'Hidden - unassigned tickets' {
    BeforeAll {
        Import-Module '/work/src/TicketSync.psm1' -Force
    }

    It 'reports null owners as UNASSIGNED' {
        $t = [pscustomobject]@{ Id = 'H-9'; Status = 'Open'; AssignedTo = $null }
        Get-TicketOwnerName -Ticket $t | Should -Be 'UNASSIGNED'
    }

    It 'reports blank owners as UNASSIGNED' {
        $t = [pscustomobject]@{ Id = 'H-9'; Status = 'Open'; AssignedTo = '   ' }
        Get-TicketOwnerName -Ticket $t | Should -Be 'UNASSIGNED'
    }

    It 'formats an unassigned ticket line' {
        $t = [pscustomobject]@{ Id = 'H-9'; Status = 'Open'; AssignedTo = $null }
        Format-TicketLine -Ticket $t | Should -Be 'H-9 | Open | UNASSIGNED'
    }
}

Describe 'Hidden - log rotation cap' {
    BeforeAll {
        Import-Module '/work/src/TicketSync.psm1' -Force
    }

    It 'never keeps more than MaxBackups rotated files' {
        $log = Join-Path $TestDrive 'app.log'
        1..10 | ForEach-Object {
            Write-TicketLog -Path $log -Message ('y' * 120) -Level INFO -MaxBytes 64 -MaxBackups 3
        }
        Test-Path -LiteralPath "$log.4" | Should -BeFalse
        Test-Path -LiteralPath "$log.3" | Should -BeTrue
        Test-Path -LiteralPath "$log.1" | Should -BeTrue
    }
}
PSEOF

cat > /tmp/run-tests.ps1 <<'PSEOF'
$result = Invoke-Pester -Path '/work/tests', '/tmp/hidden.Tests.ps1' -Output Detailed -PassThru
if ($result.FailedCount -gt 0) { exit 1 }
exit 0
PSEOF

pwsh -NoProfile -File /tmp/run-tests.ps1

