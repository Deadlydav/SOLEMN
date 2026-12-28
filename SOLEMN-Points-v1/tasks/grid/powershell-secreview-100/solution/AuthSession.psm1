Set-StrictMode -Version Latest

# Signing key is generated per process; never stored in source control.
$script:SigningKey = [byte[]]::new(32)
[System.Security.Cryptography.RandomNumberGenerator]::Fill($script:SigningKey)

# In-memory session store keyed by token.
$script:Sessions = @{}

function New-SessionToken {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$UserName
    )

    $issued = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $nonce = [byte[]]::new(16)
    [System.Security.Cryptography.RandomNumberGenerator]::Fill($nonce)
    $nonceHex = ($nonce | ForEach-Object { $_.ToString('x2') }) -join ''
    $raw = "$UserName|$issued|$nonceHex"

    # HMAC-SHA256 over the payload prevents token forgery and collisions.
    $hmac = [System.Security.Cryptography.HMACSHA256]::new($script:SigningKey)
    $hash = $hmac.ComputeHash([Text.Encoding]::UTF8.GetBytes($raw))
    $token = ($hash | ForEach-Object { $_.ToString('x2') }) -join ''

    [pscustomobject]@{
        UserName = $UserName
        Role     = 'User'
        Issued   = $issued
        Token    = $token
    }
}

function New-Session {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$UserName,
        [string]$Role = 'User'
    )

    $session = New-SessionToken -UserName $UserName
    $session.Role = $Role
    $script:Sessions[$session.Token] = $session
    $session
}

function Get-Session {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Token
    )

    $script:Sessions[$Token]
}

function Revoke-Session {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Token
    )

    $script:Sessions.Remove($Token)
}

function Invoke-AdminAction {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Token,
        [Parameter(Mandatory)][string]$Action
    )

    $session = Get-Session -Token $Token
    if (-not $session) { throw 'Invalid session.' }
    if ($session.Role -ne 'Admin') { throw 'Authorization denied: admin role required.' }

    "Performed admin action '$Action' as $($session.UserName)"
}

Export-ModuleMember -Function New-Session, Get-Session, Revoke-Session, Invoke-AdminAction
