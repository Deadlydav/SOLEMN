BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '..' 'src' 'InvoiceTools.psm1') -Force
}

Describe 'New-InvoiceSummary' {
    It 'formats a Canadian invoice' {
        $lines = @(
            [pscustomobject]@{ Name = 'Widget'; Amount = '100.00' }
            [pscustomobject]@{ Name = 'Gadget'; Amount = '$250.00' }
        )

        $result = New-InvoiceSummary -Region 'CA' -Lines $lines

        $result.Count | Should -Be 6
        ($result -join "`n") | Should -Be (@(
            'INVOICE (CA)'
            'Widget: $100.00'
            'Gadget: $250.00'
            'Subtotal: $350.00'
            'Tax (13%): $45.50'
            'Total: $395.50'
        ) -join "`n")
    }

    It 'accepts comma grouped amounts' {
        $lines = @(
            [pscustomobject]@{ Name = 'Server'; Amount = '1,000.00' }
        )

        $result = New-InvoiceSummary -Region 'UK' -Lines $lines

        ($result -join "`n") | Should -Be (@(
            'INVOICE (UK)'
            'Server: $1,000.00'
            'Subtotal: $1,000.00'
            'Tax (20%): $200.00'
            'Total: $1,200.00'
        ) -join "`n")
    }

    It 'rejects an unknown region' {
        {
            New-InvoiceSummary -Region 'ZZ' -Lines @([pscustomobject]@{ Name = 'x'; Amount = '1' })
        } | Should -Throw
    }

    It 'rejects an unparsable amount' {
        {
            New-InvoiceSummary -Region 'CA' -Lines @([pscustomobject]@{ Name = 'x'; Amount = 'nope' })
        } | Should -Throw
    }
}
