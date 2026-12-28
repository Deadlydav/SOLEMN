@{
    RootModule        = 'AuthSession.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = 'b1f0a2c4-5d6e-4f70-8a9b-0c1d2e3f4a5b'
    Author            = 'Platform Team'
    Description       = 'Authentication and session handling for the internal API.'
    PowerShellVersion = '7.0'
    FunctionsToExport = @('New-Session','Get-Session','Revoke-Session','Invoke-AdminAction')
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
}
