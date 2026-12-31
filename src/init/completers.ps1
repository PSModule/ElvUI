Register-ArgumentCompleter -CommandName Install-ElvUI, Update-ElvUI -ParameterName Flavor -ScriptBlock {
    param($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)
    $null = $commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters

    $wowPath = if ($fakeBoundParameters.ContainsKey('WoWPath')) {
        $fakeBoundParameters['WoWPath']
    } else {
        Get-WoWDefaultPath
    }

    # Match the typed text with or without an opening quote.
    $typedQuote = $wordToComplete -match '^[''"]'
    $typedText = $wordToComplete.Trim('''', '"')

    @('Auto') + @(Get-WoWInstalledFlavor -WoWPath $wowPath) | Where-Object { $_ -like "$typedText*" } | ForEach-Object {
        # Use single quotes when the user typed a quote, or when the parser does not read the value as one bare word.
        $tokens = $null
        $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseInput("Command -Parameter $_", [ref] $tokens, [ref] $errors)
        $elements = $ast.EndBlock.Statements[0].PipelineElements[0].CommandElements
        $value = $elements[2]
        $isBareWord = (
            $errors.Count -eq 0 -and $elements.Count -eq 3 -and
            $value -is [System.Management.Automation.Language.StringConstantExpressionAst] -and
            $value.StringConstantType -eq 'BareWord' -and $value.Value -eq $_
        )
        $completionText = if ($typedQuote -or -not $isBareWord) {
            "'$([System.Management.Automation.Language.CodeGeneration]::EscapeSingleQuotedStringContent($_))'"
        } else {
            $_
        }
        [System.Management.Automation.CompletionResult]::new($completionText, $_, 'ParameterValue', $_)
    }
}