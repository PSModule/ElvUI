#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '6.1.0'; MaximumVersion = '6.*' }

[Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSReviewUnusedParameter', '',
    Justification = 'Required for Pester tests'
)]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSUseDeclaredVarsMoreThanAssignments', '',
    Justification = 'Required for Pester tests'
)]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSUseShouldProcessForStateChangingFunctions', '',
    Justification = 'Test helper functions'
)]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSProvideCommentHelp', '',
    Justification = 'Test helper functions'
)]
[CmdletBinding()]
param()

Describe 'Install-ElvUI' {
    It 'Should throw when WoW path does not exist' {
        { Install-ElvUI -WoWPath 'TestDrive:\NonExistent' } | Should-Throw
    }

    BeforeAll {
        # The module-owned Tukui API and download functions return a local package, so the real install runs offline.
        $packageSource = Join-Path -Path $TestDrive -ChildPath 'package'
        foreach ($name in 'ElvUI', 'ElvUI_Libraries', 'ElvUI_Options') {
            $null = New-Item -ItemType Directory -Path (Join-Path -Path $packageSource -ChildPath $name)
            Set-Content -Path (Join-Path -Path $packageSource -ChildPath "$name\$name.toc") -Value '## Version: v16.05'
        }
        $script:packageZip = Join-Path -Path $TestDrive -ChildPath 'elvui.zip'
        Compress-Archive -Path (Join-Path -Path $packageSource -ChildPath '*') -DestinationPath $script:packageZip

        Mock -ModuleName ElvUI Get-TukuiAddon {
            [PSCustomObject]@{
                Name        = 'ElvUI'
                Slug        = 'elvui'
                Version     = '16.05'
                DownloadUrl = 'https://example.invalid/elvui.zip'
                Directories = @('ElvUI', 'ElvUI_Libraries', 'ElvUI_Options')
            }
        }
        Mock -ModuleName ElvUI Save-TukuiAddonArchive { Copy-Item -LiteralPath $script:packageZip -Destination $Path }

        function New-TestWoWFolder {
            param(
                [string[]] $GameFolder,
                [switch] $WithoutAddOns
            )
            $wowPath = Join-Path -Path $TestDrive -ChildPath ([guid]::NewGuid().ToString('N'))
            $null = New-Item -ItemType Directory -Path $wowPath
            foreach ($folder in $GameFolder) {
                $gamePath = Join-Path -Path $wowPath -ChildPath $folder
                if ($WithoutAddOns) {
                    $null = New-Item -ItemType Directory -Path $gamePath
                } else {
                    $null = New-Item -ItemType Directory -Path (Join-Path -Path $gamePath -ChildPath 'Interface\AddOns')
                }
            }
            $wowPath
        }

        function Test-ElvUIInstalled {
            param(
                [string] $WoWPath,
                [string] $GameFolder
            )
            Test-Path -LiteralPath (Join-Path -Path $WoWPath -ChildPath "$GameFolder\Interface\AddOns\ElvUI\ElvUI.toc")
        }
    }

    Context 'Game version selection' {
        It 'Installs into every installed game version when no Flavor is given' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_', '_forever_'

            Install-ElvUI -WoWPath $wowPath

            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_retail_' | Should-BeTrue
            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_forever_' | Should-BeTrue
            Test-Path -LiteralPath (Join-Path -Path $wowPath -ChildPath '_classic_') | Should-BeFalse
        }

        It 'Installs only into Forever when Flavor is Forever' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_', '_forever_'

            Install-ElvUI -WoWPath $wowPath -Flavor Forever

            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_forever_' | Should-BeTrue
            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_retail_' | Should-BeFalse
        }

        It 'Installs into each given game version' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_', '_classic_', '_classic_era_', '_forever_'

            Install-ElvUI -WoWPath $wowPath -Flavor Classic, ClassicEra

            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_classic_' | Should-BeTrue
            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_classic_era_' | Should-BeTrue
            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_retail_' | Should-BeFalse
            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_forever_' | Should-BeFalse
        }

        It 'Installs one time when the same game version is given with different letter case' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_'
            $script:downloadCount = 0
            Mock -ModuleName ElvUI Save-TukuiAddonArchive {
                $script:downloadCount++
                Copy-Item -LiteralPath $script:packageZip -Destination $Path
            }

            Install-ElvUI -WoWPath $wowPath -Flavor Retail, retail

            Should-Be -Actual $script:downloadCount -Expected 1
            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_retail_' | Should-BeTrue
        }

        It 'Installs without another prompt after the install is approved with -Confirm' {
            # -Confirm sets $ConfirmPreference to 'Low' for all code that the approved install runs.
            # A non-interactive process fails at once on a prompt, so any extra prompt fails this test.
            # Only the network call is replaced; Invoke-WebRequest is shadowed so that Save-TukuiAddonArchive still runs.
            $addOnsPath = Join-Path -Path (New-TestWoWFolder -GameFolder '_forever_') -ChildPath '_forever_\Interface\AddOns'
            $module = Get-Module -Name ElvUI
            $moduleFile = Join-Path -Path $module.ModuleBase -ChildPath "$($module.Name).psd1"
            if (-not (Test-Path -LiteralPath $moduleFile)) {
                $moduleFile = $module.Path
            }
            $child = @"
`$ErrorActionPreference = 'Stop'
`$PSStyle.OutputRendering = 'PlainText'
Import-Module -Name '$moduleFile'
& (Get-Module -Name ElvUI) {
    `$script:packageZip = '$script:packageZip'
    function script:Invoke-WebRequest { param(`$Uri, `$OutFile, `$ErrorAction) Copy-Item -LiteralPath `$script:packageZip -Destination `$OutFile }
    `$ConfirmPreference = 'Low'
    `$addon = [PSCustomObject]@{
        Name        = 'ElvUI'
        Slug        = 'elvui'
        Version     = '16.05'
        DownloadUrl = 'https://example.invalid/elvui.zip'
        Directories = @('ElvUI', 'ElvUI_Libraries', 'ElvUI_Options')
    }
    Install-TukuiAddon -AddOnsPath '$addOnsPath' -Addon `$addon
}
"@
            $pwsh = (Get-Process -Id $PID).Path

            $output = & $pwsh -NoProfile -NonInteractive -Command $child 2>&1

            Should-Be -Actual $LASTEXITCODE -Expected 0 -Because "the install must not prompt again: $output"
            Test-Path -LiteralPath (Join-Path -Path $addOnsPath -ChildPath 'ElvUI\ElvUI.toc') | Should-BeTrue
        }

        It 'Creates Interface\AddOns when the game folder does not have it' {
            $wowPath = New-TestWoWFolder -GameFolder '_forever_' -WithoutAddOns

            Install-ElvUI -WoWPath $wowPath -Flavor Forever

            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_forever_' | Should-BeTrue
        }

        It 'Throws with the next step when no game version is installed' {
            $wowPath = New-TestWoWFolder

            { Install-ElvUI -WoWPath $wowPath } | Should-Throw -ExceptionMessage '*No World of Warcraft game version*Use -WoWPath*'
        }

        It 'Throws with the next step when the given game version is not installed' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_'

            { Install-ElvUI -WoWPath $wowPath -Flavor Forever } | Should-Throw -ExceptionMessage "*'Forever' is not installed*-WoWPath*"
            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_retail_' | Should-BeFalse
        }

        It 'Throws with the next step when Auto is combined with another game version' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_'

            { Install-ElvUI -WoWPath $wowPath -Flavor Auto, Retail } | Should-Throw -ExceptionMessage "*Use 'Auto' alone*"
        }

        It 'Throws with the valid names when the game version name is unknown' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_'

            $expectedMessage = '*Unknown game version*Use one of these values: Auto, Retail, Classic, ClassicEra, Forever*'
            { Install-ElvUI -WoWPath $wowPath -Flavor '_retail_' } | Should-Throw -ExceptionMessage $expectedMessage
            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_retail_' | Should-BeFalse
        }

        It 'Completes Flavor with Auto and only the installed game versions' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_', '_forever_'
            $line = "Install-ElvUI -WoWPath '$wowPath' -Flavor "

            $completion = TabExpansion2 -inputScript $line -cursorColumn $line.Length

            Should-BeCollection -Actual @($completion.CompletionMatches.CompletionText) -Expected @('Auto', 'Retail', 'Forever')
        }

        It 'Completes Flavor names that start with the typed text, regardless of letter case' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_', '_forever_'
            $line = "Install-ElvUI -WoWPath '$wowPath' -Flavor fOr"

            $completion = TabExpansion2 -inputScript $line -cursorColumn $line.Length

            Should-BeCollection -Actual @($completion.CompletionMatches.CompletionText) -Expected @('Forever')
        }

        It 'Completes Flavor with a single-quoted value when the typed text starts with <Quote>' -ForEach @(
            @{ Quote = "'" }
            @{ Quote = '"' }
        ) {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_', '_forever_'
            $line = "Install-ElvUI -WoWPath '$wowPath' -Flavor $($Quote)For"

            $completion = TabExpansion2 -inputScript $line -cursorColumn $line.Length

            Should-BeCollection -Actual @($completion.CompletionMatches.CompletionText) -Expected @("'Forever'")
        }

        It 'Completes Flavor with a single-quoted value when the name <Name> needs quotes' -ForEach @(
            @{ Name = "Test's Version"; Expected = "'Test''s Version'" }
            @{ Name = 'Test$Version'; Expected = "'Test`$Version'" }
        ) {
            $wowPath = New-TestWoWFolder -GameFolder '_test_'
            InModuleScope ElvUI -Parameters @{ Name = $Name } { param($Name) $script:WoWFlavors[$Name] = '_test_' }
            try {
                $line = "Install-ElvUI -WoWPath '$wowPath' -Flavor Test"

                $completion = TabExpansion2 -inputScript $line -cursorColumn $line.Length

                Should-BeCollection -Actual @($completion.CompletionMatches.CompletionText) -Expected @($Expected)
            } finally {
                InModuleScope ElvUI -Parameters @{ Name = $Name } { param($Name) $script:WoWFlavors.Remove($Name) }
            }
        }

        It 'Changes nothing with -WhatIf' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_', '_forever_'
            $script:downloadCount = 0
            Mock -ModuleName ElvUI Save-TukuiAddonArchive {
                $script:downloadCount++
                Copy-Item -LiteralPath $script:packageZip -Destination $Path
            }

            Install-ElvUI -WoWPath $wowPath -WhatIf

            Should-Be -Actual $script:downloadCount -Expected 0
            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_retail_' | Should-BeFalse
            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_forever_' | Should-BeFalse
        }

        It 'Shows the game version name in the -Verbose output' {
            $wowPath = New-TestWoWFolder -GameFolder '_forever_'

            $verbose = Install-ElvUI -WoWPath $wowPath -Flavor Forever -Verbose 4>&1

            @($verbose.Message) -like '`[Forever`] Installing ElvUI 16.05*' | Should-NotBeNull
        }

        It 'Completes Flavor with only Auto when no game version is installed' {
            $wowPath = New-TestWoWFolder
            $line = "Install-ElvUI -WoWPath '$wowPath' -Flavor "

            $completion = TabExpansion2 -inputScript $line -cursorColumn $line.Length

            Should-BeCollection -Actual @($completion.CompletionMatches.CompletionText) -Expected @('Auto')
        }

        It 'Completes Flavor with only Auto when WoWPath does not exist' {
            $wowPath = Join-Path -Path $TestDrive -ChildPath 'NotThere'
            $line = "Install-ElvUI -WoWPath '$wowPath' -Flavor "

            $completion = TabExpansion2 -inputScript $line -cursorColumn $line.Length

            Should-BeCollection -Actual @($completion.CompletionMatches.CompletionText) -Expected @('Auto')
        }

        It 'Completes Flavor with only Auto when the WoWPath drive does not exist' {
            $line = "Install-ElvUI -WoWPath 'NoSuchDrive:\World of Warcraft' -Flavor "

            $completion = TabExpansion2 -inputScript $line -cursorColumn $line.Length

            Should-BeCollection -Actual @($completion.CompletionMatches.CompletionText) -Expected @('Auto')
        }

        It 'Throws with the next step when the WoWPath drive does not exist' {
            $expectedMessage = '*No World of Warcraft game version*Use -WoWPath*'
            { Install-ElvUI -WoWPath 'NoSuchDrive:\World of Warcraft' } | Should-Throw -ExceptionMessage $expectedMessage
        }
    }

    Context 'Default WoW installation folder' {
        BeforeEach {
            # The module-owned default folder function returns a test folder, so the test does not change a real WoW installation.
            $wowPath = New-TestWoWFolder -GameFolder '_forever_'
            $script:defaultWoWPath = $wowPath
            Mock -ModuleName ElvUI Get-WoWDefaultPath { $script:defaultWoWPath }

            # Safety guard: stop before the test can change a real WoW installation.
            $resolvedPaths = InModuleScope ElvUI {
                Get-WoWAddOnsPath -WoWPath (Get-WoWDefaultPath) -Flavor Auto | Select-Object -ExpandProperty AddOnsPath
            }
            @($resolvedPaths).Count | Should-BeGreaterThan 0
            foreach ($resolvedPath in $resolvedPaths) {
                $resolvedPath | Should-BeLikeString "$TestDrive*"
            }
        }

        It 'Installs into the default folder when WoWPath is not given' {
            Install-ElvUI

            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_forever_' | Should-BeTrue
        }

        It 'Completes Flavor from the default folder when WoWPath is not given' {
            $line = 'Install-ElvUI -Flavor '

            $completion = TabExpansion2 -inputScript $line -cursorColumn $line.Length

            Should-BeCollection -Actual @($completion.CompletionMatches.CompletionText) -Expected @('Auto', 'Forever')
        }
    }
}
