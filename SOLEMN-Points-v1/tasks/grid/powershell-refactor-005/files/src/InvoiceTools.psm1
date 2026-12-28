# InvoiceTools.psm1
# Invoice and tax calculation helpers.

function New-InvoiceSummary {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Region,
        [Parameter(Mandatory)][object[]]$Lines
    )

    # First pass: add up the subtotal.
    $subtotal = 0.0
    foreach ($line in $Lines) {
        $raw = [string]$line.Amount
        if ($raw -match '^\s*\$?\s*([0-9,]+(\.[0-9]{1,2})?)\s*$') {
            $clean = $Matches[1] -replace ',', ''
            $value = [double]$clean
        }
        else {
            throw "Invalid amount: '$raw'"
        }
        $subtotal += $value
    }

    # Work out the tax rate for the region.
    $rate = $null
    switch ($Region) {
        'CA' { $rate = 0.13 }
        'US' { $rate = 0.07 }
        'UK' { $rate = 0.20 }
        default { throw "Unknown region: '$Region'" }
    }

    $tax = $subtotal * $rate
    $total = $subtotal + $tax

    # Second pass: parse the lines again so we can print them.
    $parsed = @()
    foreach ($line in $Lines) {
        $raw = [string]$line.Amount
        if ($raw -match '^\s*\$?\s*([0-9,]+(\.[0-9]{1,2})?)\s*$') {
            $clean = $Matches[1] -replace ',', ''
            $value = [double]$clean
        }
        else {
            throw "Invalid amount: '$raw'"
        }
        $parsed += [pscustomobject]@{ Name = $line.Name; Value = $value }
    }

    $out = New-Object System.Collections.Generic.List[string]
    $out.Add("INVOICE ($Region)")
    foreach ($p in $parsed) {
        $out.Add(('{0}: {1}' -f $p.Name, ('$' + $p.Value.ToString('N2', [System.Globalization.CultureInfo]::InvariantCulture))))
    }
    $out.Add(('Subtotal: {0}' -f ('$' + $subtotal.ToString('N2', [System.Globalization.CultureInfo]::InvariantCulture))))
    $out.Add(('Tax ({0}%): {1}' -f [int]($rate * 100), ('$' + $tax.ToString('N2', [System.Globalization.CultureInfo]::InvariantCulture))))
    $out.Add(('Total: {0}' -f ('$' + $total.ToString('N2', [System.Globalization.CultureInfo]::InvariantCulture))))
    return $out.ToArray()
}

Export-ModuleMember -Function New-InvoiceSummary
