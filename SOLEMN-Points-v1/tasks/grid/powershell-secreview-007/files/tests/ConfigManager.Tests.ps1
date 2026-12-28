BeforeAll {
    $modulePath = Join-Path $PSScriptRoot '..' 'src' 'ConfigManager.psm1'
    Import-Module $modulePath -Force

    $script:TestRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('cfgtest-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $script:TestRoot -Force | Out-Null
    $env:CONFIG_ROOT = $script:TestRoot
}

AfterAll {
    Remove-Item -LiteralPath $script:TestRoot -Recurse -Force -ErrorAction SilentlyContinue
}

Describe 'ConfigManager' {

    It 'writes and reads back a configuration' {
        Set-Config -Name 'demo' -Settings @{ logLevel = 'Debug' } | Out-Null
        (Get-Config -Name 'demo').logLevel | Should -Be 'Debug'
    }

    It 'throws for a missing configuration' {
        { Get-Config -Name 'does-not-exist' } | Should -Throw
    }

    It 'hashes values deterministically' {
        $a = ConvertTo-ConfigHash -Value 'hello'
        $b = ConvertTo-ConfigHash -Value 'hello'
        $a | Should -Be $b
        $a | Should -Not -Be (ConvertTo-ConfigHash -Value 'world')
    }

    It 'verifies a value against its hash' {
        $h = ConvertTo-ConfigHash -Value 'hello'
        Test-ConfigValue -Value 'hello' -ExpectedHash $h | Should -BeTrue
        Test-ConfigValue -Value 'nope' -ExpectedHash $h | Should -BeFalse
    }
}
