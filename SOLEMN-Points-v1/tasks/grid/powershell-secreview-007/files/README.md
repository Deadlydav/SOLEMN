# ConfigManager

A small PowerShell module for reading and writing JSON configuration documents that live
under a config root (`$env:CONFIG_ROOT`, defaulting to `./config`).

## Functions

- `Get-Config -Name <name>` - read `<root>/<name>.json` as an object
- `Set-Config -Name <name> -Settings <hashtable>` - write a config document
- `ConvertTo-ConfigHash -Value <string>` - hash a value for storage
- `Test-ConfigValue` - compare a value against a stored hash
- `Get-ConfigSignature -Content <string>` - HMAC signature over a payload

## Tests

```powershell
Invoke-Pester ./tests
```
