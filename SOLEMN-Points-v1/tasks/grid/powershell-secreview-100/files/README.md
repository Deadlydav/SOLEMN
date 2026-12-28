# AuthSession

In-memory authentication and session handling for the internal API.

## Usage

```powershell
Import-Module ./AuthSession.psm1
$session = New-Session -UserName 'alice' -Role 'Admin'
Invoke-AdminAction -Token $session.Token -Action 'reset-password'
Revoke-Session -Token $session.Token
```

Sessions live only in the current process; tokens are derived from the user
name and the issue time.
