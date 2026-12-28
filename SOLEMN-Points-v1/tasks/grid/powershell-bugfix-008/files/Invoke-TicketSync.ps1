[CmdletBinding()]
param(
    [string]$ConfigPath = (Join-Path $PSScriptRoot 'config.json')
)

Import-Module (Join-Path $PSScriptRoot 'src' 'TicketSync.psm1') -Force

$config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
$ticketPath = Join-Path $PSScriptRoot $config.TicketFile
$logPath = Join-Path $PSScriptRoot $config.LogFile

$tickets = Get-Ticket -Path $ticketPath
$open = @(Get-OpenTicket -Ticket $tickets)
$stale = @(Get-StaleTicket -Ticket $tickets -Days $config.StaleDays -Now (Get-Date))

$logArgs = @{
    Path       = $logPath
    MaxBytes   = $config.MaxLogBytes
    MaxBackups = $config.MaxLogBackups
}

Write-TicketLog @logArgs -Level INFO -Message ('sync start: {0} ticket(s), {1} open, {2} stale' -f $tickets.Count, $open.Count, $stale.Count)

foreach ($ticket in $open) {
    Write-TicketLog @logArgs -Level INFO -Message (Format-TicketLine -Ticket $ticket)
}

foreach ($ticket in $stale) {
    Write-TicketLog @logArgs -Level WARN -Message ('stale: {0} idle since {1}' -f $ticket.Id, $ticket.LastUpdated)
}

Write-TicketLog @logArgs -Level INFO -Message 'sync complete'
