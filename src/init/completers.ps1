Register-ArgumentCompleter -CommandName Install-ElvUI, Update-ElvUI -ParameterName Flavor -ScriptBlock {
    param($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)
    $null = $commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters

    $wowPath = if ($fakeBoundParameters.ContainsKey('WoWPath')) {
        $fakeBoundParameters['WoWPath']
    } else {
        Get-WoWDefaultPath
    }

    # Support typed text with or without an opening quote. Return a single-quoted value when the user typed a quote
    # or the name has a space, because PowerShell evaluates nothing inside the value.
    $typedQuote = $wordToComplete -match '^[''"]'
    $typedText = $wordToComplete.Trim('''', '"')

    @('Auto') + @(Get-WoWInstalledFlavor -WoWPath $wowPath) | Where-Object { $_ -like "$typedText*" } | ForEach-Object {
        $completionText = if ($typedQuote -or $_ -match '\s') {
            "'$($_ -replace "'", "''")'"
        } else {
            $_
        }
        [System.Management.Automation.CompletionResult]::new($completionText, $_, 'ParameterValue', $_)
    }
}