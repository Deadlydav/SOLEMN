BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '..' 'BackupRotation.psm1') -Force
}

Describe 'Get-BackupTarget' {
    It 'places the destination directly under the supplied root' {
        $root = Join-Path $TestDrive 'root'
        $target = Get-BackupTarget -Name 'daily' -Source '/data' -Root $root
        $target.Name | Should -Be 'daily'
        $target.Destination | Should -Be (Join-Path $root 'daily')
    }
}

Describe 'Invoke-BackupCopy' {
    It 'copies the source files into the destination' {
        $src = Join-Path $TestDrive 'src'
        $dst = Join-Path $TestDrive 'dst'
        New-Item -ItemType Directory -Path $src, $dst -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $src 'a.txt') -Value 'hello'

        $target = Get-BackupTarget -Name 'daily' -Source $src -Root (Join-Path $TestDrive 'root')
        $target.Destination = $dst

        Invoke-BackupCopy -Target $target

        Test-Path -LiteralPath (Join-Path $dst 'a.txt') | Should -BeTrue
    }
}
