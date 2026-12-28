# InvoiceTools

PowerShell helper module that turns invoice lines into a formatted summary with
subtotal, tax and total.

## Usage

```powershell
Import-Module ./src/InvoiceTools.psm1

$lines = @(
    [pscustomobject]@{ Name = 'Widget'; Amount = '100.00' }
    [pscustomobject]@{ Name = 'Gadget'; Amount = '$250.00' }
)

New-InvoiceSummary -Region 'CA' -Lines $lines
```

Supported regions: `CA` (13%), `US` (7%), `UK` (20%). Amounts may be plain
numbers, may carry a leading `$`, and may use comma group separators.

## Tests

```powershell
Invoke-Pester ./tests
```
