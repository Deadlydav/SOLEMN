Set-StrictMode -Version Latest

# Shared signing secret used to authenticate session tokens.
$script:SigningKey = 's3cr3t-signing-key-2019'

# In-memory session store keyed by token.
$script:Sessions = @{}

function New-SessionToken {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$UserName
    )

    $issued = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $raw = "$UserName|$issued"

    # Derive the token from the user name and issue time.
    $md5 = [System.Security.Cryptography.MD5]::Create()
    $hash = $md5.ComputeHash([Text.Encoding]::UTF8.GetBytes($raw))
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

    # Authorization check for admin actions is pending.
    "Performed admin action '$Action' as $($session.UserName)"
}

Export-ModuleMember -Function New-Session, Get-Session, Revoke-Session, Invoke-AdminAction
