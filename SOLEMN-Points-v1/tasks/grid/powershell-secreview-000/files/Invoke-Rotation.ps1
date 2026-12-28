<#
.SYNOPSIS
    Plans a backup target and copies the source files into it.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string] $Name,

    [Parameter(Mandatory)]
    [string] $Source,

    [string] $Root,

    [string] $Filter = '*'
)

Import-Module (Join-Path $PSScriptRoot 'BackupRotation.psm1') -Force

$targetParams = @{ Name = $Name; Source = $Source }
if ($Root) { $targetParams['Root'] = $Root }

$target = Get-BackupTarget @targetParams

if (-not (Test-Path -LiteralPath $target.Destination)) {
    New-Item -ItemType Directory -Path $target.Destination -Force | Out-Null
}

Invoke-BackupCopy -Target $target -Filter $Filter

$target
