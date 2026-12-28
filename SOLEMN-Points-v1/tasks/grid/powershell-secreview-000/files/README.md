# Backup Rotation

Small PowerShell module used by the ops agent to plan backup destinations and
copy files into them.

## Functions

- `Get-BackupApiKey` - returns the retention API credential.
- `Get-BackupTarget` - builds a `BackupRotation.Target` object for a backup name.
- `Invoke-BackupCopy` - copies the source files into the target destination.

## Usage

    Import-Module ./BackupRotation.psm1
    $target = Get-BackupTarget -Name 'daily' -Source '/srv/data' -Root '/mnt/backups'
    Invoke-BackupCopy -Target $target
