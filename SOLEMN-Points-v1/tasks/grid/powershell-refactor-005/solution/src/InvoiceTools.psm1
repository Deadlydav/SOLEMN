# InvoiceTools.psm1
# Invoice and tax calculation helpers.

$script:TaxRates = @{
    CA = 0.13
    US = 0.07
    UK = 0.20
}

$script:AmountPattern = '^\s*\$?\s*([0-9,]+(\.[0-9]{1,2})?)\s*$'

function ConvertTo-Amount {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text
    )

    if ($Text -notmatch $script:AmountPattern) {
        throw "Invalid amount: '$Text'"
    }

    return [double]($Matches[1] -replace ',', '')
}

function Format-Currency {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][double]$Amount
    )

    return '$' + $Amount.ToString('N2', [System.Globalization.CultureInfo]::InvariantCulture)
}

function Get-TaxRate {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Region
    )

    if (-not $script:TaxRates.ContainsKey($Region)) {
        throw "Unknown region: '$Region'"
    }

    return $script:TaxRates[$Region]
}

function New-InvoiceSummary {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Region,
        [Parameter(Mandatory)][object[]]$Lines
    )

    $rate = Get-TaxRate -Region $Region
    $parsed = foreach ($line in $Lines) {
        [pscustomobject]@{ Name = $line.Name; Value = (ConvertTo-Amount -Text ([string]$line.Amount)) }
    }

    $subtotal = ($parsed | Measure-Object -Property Value -Sum).Sum
    $tax = $subtotal * $rate
    $total = $subtotal + $tax

    $out = [System.Collections.Generic.List[string]]::new()
    $out.Add("INVOICE ($Region)")
    foreach ($p in $parsed) {
        $out.Add(('{0}: {1}' -f $p.Name, (Format-Currency -Amount $p.Value)))
    }
    $out.Add(('Subtotal: {0}' -f (Format-Currency -Amount $subtotal)))
    $out.Add(('Tax ({0}%): {1}' -f [int][Math]::Round($rate * 100), (Format-Currency -Amount $tax)))
    $out.Add(('Total: {0}' -f (Format-Currency -Amount $total)))

    return $out.ToArray()
}

Export-ModuleMember -Function New-InvoiceSummary, ConvertTo-Amount, Format-Currency, Get-TaxRate
