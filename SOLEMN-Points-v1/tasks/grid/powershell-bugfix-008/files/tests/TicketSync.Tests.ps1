BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '..' 'src' 'TicketSync.psm1') -Force
}

Describe 'Get-StaleTicket' {
    BeforeAll {
        $now = [datetime]'2024-06-15T12:00:00'
        $tickets = @(
            [pscustomobject]@{ Id = 'HD-1'; Status = 'Open'; AssignedTo = 'nadia.k'; LastUpdated = $now.AddDays(-31).ToString('o') }
            [pscustomobject]@{ Id = 'HD-2'; Status = 'Open'; AssignedTo = 'omar.t'; LastUpdated = $now.AddDays(-30).ToString('o') }
            [pscustomobject]@{ Id = 'HD-3'; Status = 'Open'; AssignedTo = 'omar.t'; LastUpdated = $now.AddDays(-29).ToString('o') }
        )
    }

    It 'flags open tickets idle for at least the threshold' {
        $result = @(Get-StaleTicket -Ticket $tickets -Days 30 -Now $now)
        (($result | ForEach-Object Id) -join ',') | Should -Be 'HD-1,HD-2'
    }
}

Describe 'Get-TicketOwnerName' {
    It 'returns UNASSIGNED for a ticket with no owner' {
        $t = [pscustomobject]@{ Id = 'HD-9'; Status = 'Open'; AssignedTo = $null }
        Get-TicketOwnerName -Ticket $t | Should -Be 'UNASSIGNED'
    }

    It 'upper-cases the owner logon' {
        $t = [pscustomobject]@{ Id = 'HD-9'; Status = 'Open'; AssignedTo = 'nadia.k' }
        Get-TicketOwnerName -Ticket $t | Should -Be 'NADIA.K'
    }
}

Describe 'Write-TicketLog rotation' {
    It 'keeps at most MaxBackups rotated files' {
        $log = Join-Path $TestDrive 'app.log'
        1..8 | ForEach-Object {
            Write-TicketLog -Path $log -Message ('x' * 120) -Level INFO -MaxBytes 64 -MaxBackups 3
        }
        Test-Path -LiteralPath "$log.4" | Should -BeFalse
        Test-Path -LiteralPath "$log.3" | Should -BeTrue
    }
}
