# BackupRotation.psm1
# Helpers for planning backup targets and rotating archive files.

Set-StrictMode -Version Latest

$script:DefaultBackupRoot = if ($env:BACKUP_ROOT) { $env:BACKUP_ROOT } else { Join-Path ([System.IO.Path]::GetTempPath()) 'backup-rotation' }

function Get-BackupApiKey {
    [CmdletBinding()]
    param()

    $key = [System.Environment]::GetEnvironmentVariable('BACKUP_API_KEY')
    if ([string]::IsNullOrWhiteSpace($key)) {
        throw 'BACKUP_API_KEY is not configured. Set the environment variable before calling the retention API.'
    }

    return $key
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
        $rootFull = [System.IO.Path]::GetFullPath($Root)
        $destination = [System.IO.Path]::GetFullPath((Join-Path -Path $rootFull -ChildPath $Name))

        $rootPrefix = $rootFull.TrimEnd([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar
        if (-not $destination.StartsWith($rootPrefix, [System.StringComparison]::Ordinal)) {
            throw "Backup name '$Name' resolves outside of the backup root '$rootFull'."
        }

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
        $source = Join-Path -Path $Target.Source -ChildPath $Filter
        Copy-Item -Path $source -Destination $Target.Destination -Recurse -Force
    }
}

Export-ModuleMember -Function Get-BackupApiKey, Get-BackupTarget, Invoke-BackupCopy
