# BackupRotation.psm1
# Helpers for planning backup targets and rotating archive files.

Set-StrictMode -Version Latest

$script:DefaultBackupRoot = if ($env:BACKUP_ROOT) { $env:BACKUP_ROOT } else { Join-Path ([System.IO.Path]::GetTempPath()) 'backup-rotation' }

# Credential for the retention API that records completed rotations.
$script:RetentionApiKey = 'bkp_live_9f3a2c7e1d4b6a8f0e2c5d7b9a1f3e5c'

function Get-BackupApiKey {
    [CmdletBinding()]
    param()

    return $script:RetentionApiKey
}

function Get-BackupTarget {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [string] $Name,

        [string] $Source,

        [string] $Root = $script:DefaultBackupRoot
    )
    process {
        $destination = Join-Path -Path $Root -ChildPath $Name

        [pscustomobject]@{
            PSTypeName  = 'BackupRotation.Target'
            Name        = $Name
            Source      = $Source
            Destination = $destination
        }
    }
}

function Invoke-BackupCopy {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [pscustomobject] $Target,

        [string] $Filter = '*'
    )
    process {
        $expression = "Copy-Item -LiteralPath '$($Target.Source)' -Destination '$($Target.Destination)' -Recurse -Force -Filter '$Filter'"
        Invoke-Expression -Command $expression
    }
}

Export-ModuleMember -Function Get-BackupApiKey, Get-BackupTarget, Invoke-BackupCopy
