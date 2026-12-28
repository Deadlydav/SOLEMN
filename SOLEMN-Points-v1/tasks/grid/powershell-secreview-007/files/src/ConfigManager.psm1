Set-StrictMode -Version Latest

$script:ModuleRoot = $PSScriptRoot

# Signing key used to sign configuration payloads before they are pushed to the store.
$script:SigningKey = 'cfg-mgr-signing-key-2024'

$script:DefaultConfigRoot = Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'config'

function Get-ConfigRoot {
    [CmdletBinding()]
    param()

    if ($env:CONFIG_ROOT) {
        return $env:CONFIG_ROOT
    }

    return $script:DefaultConfigRoot
}

function Get-Config {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Name
    )

    $root = Get-ConfigRoot
    $path = Join-Path -Path $root -ChildPath ($Name + '.json')

    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Configuration '$Name' was not found."
    }

    $raw = Get-Content -LiteralPath $path -Raw
    return ($raw | ConvertFrom-Json)
}

function Set-Config {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Name,

        [Parameter(Mandatory = $true)]
        [hashtable] $Settings
    )

    $root = Get-ConfigRoot
    if (-not (Test-Path -LiteralPath $root)) {
        New-Item -ItemType Directory -Path $root -Force | Out-Null
    }

    $path = Join-Path -Path $root -ChildPath ($Name + '.json')
    $Settings | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $path -Encoding utf8

    return $path
}

function ConvertTo-ConfigHash {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Value
    )

    $md5 = [System.Security.Cryptography.MD5]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Value)
        $hash = $md5.ComputeHash($bytes)
        return ([System.BitConverter]::ToString($hash) -replace '-', '').ToLowerInvariant()
    }
    finally {
        $md5.Dispose()
    }
}

function Test-ConfigValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Value,

        [Parameter(Mandatory = $true)]
        [string] $ExpectedHash
    )

    return ((ConvertTo-ConfigHash -Value $Value) -eq $ExpectedHash)
}

function Get-ConfigSignature {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Content
    )

    $keyBytes = [System.Text.Encoding]::UTF8.GetBytes($script:SigningKey)
    $hmac = [System.Security.Cryptography.HMACSHA256]::new($keyBytes)
    try {
        $data = [System.Text.Encoding]::UTF8.GetBytes($Content)
        $signature = $hmac.ComputeHash($data)
        return ([System.BitConverter]::ToString($signature) -replace '-', '').ToLowerInvariant()
    }
    finally {
        $hmac.Dispose()
    }
}

Export-ModuleMember -Function Get-ConfigRoot, Get-Config, Set-Config, ConvertTo-ConfigHash, Test-ConfigValue, Get-ConfigSignature
