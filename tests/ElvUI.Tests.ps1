#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '6.1.0'; MaximumVersion = '6.*' }

[Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSReviewUnusedParameter', '',
    Justification = 'Required for Pester tests'
)]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSUseDeclaredVarsMoreThanAssignments', '',
    Justification = 'Required for Pester tests'
)]
[CmdletBinding()]
param()

Describe 'ElvUI' {
    It 'Uses the Battle.net installer default folder for this platform' {
        # Battle.net installs to /Applications on macOS and to Program Files (x86) on Windows. There is no Linux client.
        $expected = if ($IsMacOS) { '/Applications/World of Warcraft' } else { 'C:\Program Files (x86)\World of Warcraft' }

        $defaultPath = InModuleScope ElvUI { Get-WoWDefaultPath }

        Should-Be -Actual $defaultPath -Expected $expected
    }
    Context '<Name>' -ForEach @(
        @{ Name = 'Install-ElvUI'; Parameters = @('WoWPath', 'Flavor') }
        @{ Name = 'Update-ElvUI'; Parameters = @('WoWPath', 'Flavor', 'Force') }
    ) {
        It 'Completes the parameter names, including -WhatIf and -Confirm' {
            $line = "$Name -"

            $completion = TabExpansion2 -inputScript $line -cursorColumn $line.Length

            $completed = @($completion.CompletionMatches.CompletionText)
            foreach ($parameter in $Parameters + 'WhatIf', 'Confirm') {
                "-$parameter" -in $completed | Should-BeTrue -Because "-$parameter must complete"
            }
        }

        It 'Shows a synopsis, a description, and examples in Get-Help' {
            $help = Get-Help -Name $Name -Full

            $help.Synopsis | Should-BeLikeString -Expected '*ElvUI*'
            ($help.description.Text -join '').Trim() | Should-NotBeNull
            @($help.examples.example).Count | Should-BeGreaterThan 0
        }

        It 'Describes each parameter in Get-Help' {
            foreach ($parameter in $Parameters) {
                $text = (Get-Help -Name $Name -Parameter $parameter).description.Text -join ''
                $text.Trim().Length | Should-BeGreaterThan 0 -Because "-$parameter must have a description"
            }
        }

        It 'Links to its online help page' {
            $help = Get-Help -Name $Name -Full

            $uris = @($help.relatedLinks.navigationLink.uri)
            "https://psmodule.io/ElvUI/Functions/$Name/" -in $uris | Should-BeTrue
        }
    }
}