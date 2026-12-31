Register-ArgumentCompleter -CommandName Install-ElvUI, Update-ElvUI -ParameterName Flavor -ScriptBlock {
    param($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)
    $null = $commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters

    $wowPath = if ($fakeBoundParameters.ContainsKey('WoWPath')) {
        $fakeBoundParameters['WoWPath']
    } else {
        Get-WoWDefaultPath
    }

    @('Auto') + @(Get-WoWInstalledFlavor -WoWPath $wowPath) | Where-Object { $_ -like "$wordToComplete*" } | ForEach-Object {
        [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
    }
}