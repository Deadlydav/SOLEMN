#!/bin/bash
cd /work
set -euo pipefail
cd /work

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

cat > "$tmpdir/check.ps1" <<'PSEOF'
$ErrorActionPreference = 'Stop'
$root = (Get-Location).Path
$modulePath = Join-Path $root 'src/InvoiceTools.psm1'

if (-not (Test-Path $modulePath)) {
    Write-Host 'FAIL: src/InvoiceTools.psm1 is missing'
    exit 1
}

$text = Get-Content -Raw $modulePath
$lines = Get-Content $modulePath
$fail = $false

Import-Module $modulePath -Force

foreach ($fn in @('ConvertTo-Amount', 'Format-Currency', 'Get-TaxRate', 'New-InvoiceSummary')) {
    if (-not (Get-Command $fn -ErrorAction SilentlyContinue)) {
        Write-Host "FAIL: '$fn' is not exported by the module"
        $fail = $true
    }
}

$needle = '[0-9,]+(\.[0-9]{1,2})?'
$count = ([regex]::Matches($text, [regex]::Escape($needle))).Count
if ($count -gt 1) {
    Write-Host "FAIL: the amount regex still appears $count times"
    $fail = $true
}

$n2 = ([regex]::Matches($text, [regex]::Escape("ToString('N2'"))).Count
if ($n2 -gt 1) {
    Write-Host "FAIL: the currency formatting expression still appears $n2 times"
    $fail = $true
}

$start = -1
for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^\s*function\s+New-InvoiceSummary\b') { $start = $i; break }
}
if ($start -lt 0) {
    Write-Host 'FAIL: New-InvoiceSummary not found'
    $fail = $true
}
else {
    $end = -1
    for ($i = $start + 1; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -eq '}') { $end = $i; break }
    }
    if ($end -lt 0) {
        Write-Host 'FAIL: could not find the end of New-InvoiceSummary'
        $fail = $true
    }
    else {
        $length = $end - $start + 1
        if ($length -ge 30) {
            Write-Host "FAIL: New-InvoiceSummary is still $length lines long"
            $fail = $true
        }
    }
}

if ($fail) { exit 1 }

$script:problems = New-Object System.Collections.Generic.List[string]

function Test-Value($Label, $Actual, $Expected) {
    if ($Actual -ne $Expected) {
        $script:problems.Add("$Label (expected '$Expected', got '$Actual')")
    }
}

Test-Value 'ConvertTo-Amount grouped' (ConvertTo-Amount -Text '1,234.50') 1234.5
Test-Value 'ConvertTo-Amount dollar sign' (ConvertTo-Amount -Text '$99') 99
Test-Value 'ConvertTo-Amount padded' (ConvertTo-Amount -Text '  42.5  ') 42.5
Test-Value 'Format-Currency grouped' (Format-Currency -Amount 1234.5) '$1,234.50'
Test-Value 'Format-Currency zero' (Format-Currency -Amount 0) '$0.00'
Test-Value 'Get-TaxRate CA' (Get-TaxRate -Region 'CA') 0.13
Test-Value 'Get-TaxRate US' (Get-TaxRate -Region 'US') 0.07
Test-Value 'Get-TaxRate UK' (Get-TaxRate -Region 'UK') 0.20

foreach ($case in @(
    @{ Label = 'ConvertTo-Amount rejects junk'; Script = { ConvertTo-Amount -Text 'abc' } }
    @{ Label = 'Get-TaxRate rejects unknown region'; Script = { Get-TaxRate -Region 'ZZ' } }
    @{ Label = 'New-InvoiceSummary rejects unknown region'; Script = { New-InvoiceSummary -Region 'ZZ' -Lines @([pscustomobject]@{ Name = 'x'; Amount = '1' }) } }
    @{ Label = 'New-InvoiceSummary rejects junk amount'; Script = { New-InvoiceSummary -Region 'CA' -Lines @([pscustomobject]@{ Name = 'x'; Amount = 'nope' }) } }
)) {
    $threw = $false
    try { & $case.Script | Out-Null } catch { $threw = $true }
    if (-not $threw) { $script:problems.Add("$($case.Label) did not throw") }
}

$ca = New-InvoiceSummary -Region 'CA' -Lines @(
    [pscustomobject]@{ Name = 'Widget'; Amount = '100.00' }
    [pscustomobject]@{ Name = 'Gadget'; Amount = '$250.00' }
)
Test-Value 'CA invoice' ($ca -join "`n") (@(
    'INVOICE (CA)'
    'Widget: $100.00'
    'Gadget: $250.00'
    'Subtotal: $350.00'
    'Tax (13%): $45.50'
    'Total: $395.50'
) -join "`n")

$us = New-InvoiceSummary -Region 'US' -Lines @(
    [pscustomobject]@{ Name = 'A'; Amount = '10' }
    [pscustomobject]@{ Name = 'B'; Amount = '20' }
)
Test-Value 'US invoice' ($us -join "`n") (@(
    'INVOICE (US)'
    'A: $10.00'
    'B: $20.00'
    'Subtotal: $30.00'
    'Tax (7%): $2.10'
    'Total: $32.10'
) -join "`n")

$uk = New-InvoiceSummary -Region 'UK' -Lines @(
    [pscustomobject]@{ Name = 'Server'; Amount = '1,000.00' }
)
Test-Value 'UK invoice' ($uk -join "`n") (@(
    'INVOICE (UK)'
    'Server: $1,000.00'
    'Subtotal: $1,000.00'
    'Tax (20%): $200.00'
    'Total: $1,200.00'
) -join "`n")

if ($script:problems.Count -gt 0) {
    foreach ($p in $script:problems) { Write-Host "FAIL: $p" }
    exit 1
}

$result = Invoke-Pester -Path (Join-Path $root 'tests') -PassThru -Output Detailed
if ($result.FailedCount -gt 0) {
    Write-Host "FAIL: $($result.FailedCount) Pester test(s) failed"
    exit 1
}

Write-Host 'All checks passed'
exit 0
PSEOF

pwsh -NoProfile -File "$tmpdir/check.ps1"

