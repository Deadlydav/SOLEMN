<#
    TicketSync - shared helpers for the nightly helpdesk ticket sync job.
#>

function Get-Ticket {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path
    )

    $raw = Get-Content -LiteralPath $Path -Raw
    if ([string]::IsNullOrWhiteSpace($raw)) { return @() }
    return @($raw | ConvertFrom-Json)
}

function Get-OpenTicket {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Ticket
    )

    $Ticket | Where-Object { $_.Status -ne 'Closed' -and $_.Status -ne 'Resolved' }
}

function Get-StaleTicket {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Ticket,
        [int]$Days = 30,
        [datetime]$Now = (Get-Date)
    )

    $Ticket | Where-Object {
        $_.Status -eq 'Open' -and
        ($Now - [datetime]$_.LastUpdated).TotalDays -ge $Days
    }
}

function Get-TicketOwnerName {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowNull()]$Ticket
    )

    if ($null -eq $Ticket -or [string]::IsNullOrWhiteSpace([string]$Ticket.AssignedTo)) {
        return 'UNASSIGNED'
    }

    return $Ticket.AssignedTo.ToUpper()
}

function Format-TicketLine {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowNull()]$Ticket
    )

    $owner = Get-TicketOwnerName -Ticket $Ticket
    return '{0} | {1} | {2}' -f $Ticket.Id, $Ticket.Status, $owner
}

function Write-TicketLog {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Message,
        [ValidateSet('INFO', 'WARN', 'ERROR')][string]$Level = 'INFO',
        [int]$MaxBytes = 1048576,
        [int]$MaxBackups = 3
    )

    $dir = Split-Path -Parent $Path
    if ($dir -and -not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }

    if (Test-Path -LiteralPath $Path) {
        $size = (Get-Item -LiteralPath $Path).Length
        if ($size -ge $MaxBytes) {
            for ($i = $MaxBackups - 1; $i -ge 1; $i--) {
                $src = "$Path.$i"
                if (Test-Path -LiteralPath $src) {
                    Move-Item -LiteralPath $src -Destination "$Path.$($i + 1)" -Force
                }
            }
            Move-Item -LiteralPath $Path -Destination "$Path.1" -Force
        }
    }

    $stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    Add-Content -LiteralPath $Path -Value ('{0} [{1}] {2}' -f $stamp, $Level, $Message)
}

Export-ModuleMember -Function Get-Ticket, Get-OpenTicket, Get-StaleTicket, Get-TicketOwnerName, Format-TicketLine, Write-TicketLog
