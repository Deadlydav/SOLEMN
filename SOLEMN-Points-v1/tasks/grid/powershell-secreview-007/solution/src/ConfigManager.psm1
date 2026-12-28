Set-StrictMode -Version Latest

$script:ModuleRoot = $PSScriptRoot

$script:DefaultConfigRoot = Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'config'

function Get-ConfigRoot {
    [CmdletBinding()]
    param()

    if ($env:CONFIG_ROOT) {
        return $env:CONFIG_ROOT
    }

    return $script:DefaultConfigRoot
}

function Resolve-ConfigPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Name
    )

    if ($Name -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$') {
        throw "Configuration name '$Name' is not valid."
    }

    $root = [System.IO.Path]::GetFullPath((Get-ConfigRoot))
    $candidate = [System.IO.Path]::GetFullPath((Join-Path -Path $root -ChildPath ($Name + '.json')))
    $separator = [System.IO.Path]::DirectorySeparatorChar
    $prefix = $root.TrimEnd($separator) + $separator

    if (-not $candidate.StartsWith($prefix, [System.StringComparison]::Ordinal)) {
        throw "Configuration name '$Name' is not valid."
    }

    return $candidate
}

function Get-Config {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Name
    )

    $path = Resolve-ConfigPath -Name $Name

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

    $path = Resolve-ConfigPath -Name $Name
    $root = Split-Path -Path $path -Parent

    if (-not (Test-Path -LiteralPath $root)) {
        New-Item -ItemType Directory -Path $root -Force | Out-Null
    }

    $Settings | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $path -Encoding utf8

    return $path
}

function ConvertTo-ConfigHash {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Value
    )

    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Value)
        $hash = $sha.ComputeHash($bytes)
        return ([System.BitConverter]::ToString($hash) -replace '-', '').ToLowerInvariant()
    }
    finally {
        $sha.Dispose()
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

    $key = $env:CONFIGMGR_SIGNING_KEY
    if ([string]::IsNullOrWhiteSpace($key)) {
        throw 'The CONFIGMGR_SIGNING_KEY environment variable must be set before signing configuration payloads.'
    }

    $keyBytes = [System.Text.Encoding]::UTF8.GetBytes($key)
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
