Register-ArgumentCompleter -CommandName Install-ElvUI, Update-ElvUI -ParameterName Flavor -ScriptBlock {
    param($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)
    $null = $commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters

    $wowPath = 'C:\Program Files (x86)\World of Warcraft'
    if ($fakeBoundParameters.ContainsKey('WoWPath')) {
        $wowPath = $fakeBoundParameters['WoWPath']
    }

    $installed = try {
        Get-WoWAddOnsPath -WoWPath $wowPath -Flavor Auto | Select-Object -ExpandProperty Flavor
    } catch {
        @()
    }

    @('Auto') + @($installed) | Where-Object { $_ -like "$wordToComplete*" } | ForEach-Object {
        [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
    }
}
