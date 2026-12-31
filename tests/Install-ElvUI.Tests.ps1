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
    It 'Should be available' {
        Get-Command Install-ElvUI -ErrorAction SilentlyContinue | Should-NotBeNull
    }
    It 'Should have WoWPath parameter' {
        (Get-Command Install-ElvUI).Parameters.ContainsKey('WoWPath') | Should-BeTrue
    }
    It 'Should have Flavor parameter' {
        (Get-Command Install-ElvUI).Parameters.ContainsKey('Flavor') | Should-BeTrue
    }
    It 'Should throw when WoW path does not exist' {
        { Install-ElvUI -WoWPath 'TestDrive:\NonExistent' } | Should-Throw
    }

    BeforeAll {
        # The Tukui API and download are replaced with a local package so the real install runs offline.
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
        Mock -ModuleName ElvUI Invoke-WebRequest { Copy-Item -LiteralPath $script:packageZip -Destination $OutFile }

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

        It 'Creates Interface\AddOns when the game folder does not have it' {
            $wowPath = New-TestWoWFolder -GameFolder '_forever_' -WithoutAddOns

            Install-ElvUI -WoWPath $wowPath -Flavor Forever

            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_forever_' | Should-BeTrue
        }

        It 'Throws when no game version is installed' {
            $wowPath = New-TestWoWFolder

            { Install-ElvUI -WoWPath $wowPath } | Should-Throw -ExceptionMessage '*No World of Warcraft game version*'
        }

        It 'Throws when the given game version is not installed' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_'

            { Install-ElvUI -WoWPath $wowPath -Flavor Forever } | Should-Throw -ExceptionMessage '*Forever*'
            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_retail_' | Should-BeFalse
        }

        It 'Throws when Auto is combined with another game version' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_'

            { Install-ElvUI -WoWPath $wowPath -Flavor Auto, Retail } | Should-Throw -ExceptionMessage '*Auto*'
        }

        It 'Throws when the game version name is unknown' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_'

            { Install-ElvUI -WoWPath $wowPath -Flavor '_retail_' } | Should-Throw -ExceptionMessage '*Unknown game version*'
            Test-ElvUIInstalled -WoWPath $wowPath -GameFolder '_retail_' | Should-BeFalse
        }

        It 'Completes Flavor with Auto and only the installed game versions' {
            $wowPath = New-TestWoWFolder -GameFolder '_retail_', '_forever_'
            $line = "Install-ElvUI -WoWPath '$wowPath' -Flavor "

            $completion = TabExpansion2 -inputScript $line -cursorColumn $line.Length

            Should-BeCollection -Actual @($completion.CompletionMatches.CompletionText) -Expected @('Auto', 'Retail', 'Forever')
        }

        It 'Completes Flavor with only Auto when no game version is installed' {
            $wowPath = New-TestWoWFolder
            $line = "Install-ElvUI -WoWPath '$wowPath' -Flavor "

            $completion = TabExpansion2 -inputScript $line -cursorColumn $line.Length

            Should-BeCollection -Actual @($completion.CompletionMatches.CompletionText) -Expected @('Auto')
        }
    }

    Context 'Default WoW installation folder' {
        BeforeAll {
            $script:originalDefaultPath = InModuleScope ElvUI { $script:WoWDefaultPath }
        }

        BeforeEach {
            # The installer default is replaced with a test folder so the test does not change a real WoW installation.
            $wowPath = New-TestWoWFolder -GameFolder '_forever_'
            InModuleScope ElvUI -Parameters @{ Path = $wowPath } {
                param($Path)
                $script:WoWDefaultPath = $Path
            }

            # Safety guard: stop before the test can change a real WoW installation.
            $resolvedPaths = InModuleScope ElvUI { Get-WoWAddOnsPath | Select-Object -ExpandProperty AddOnsPath }
            @($resolvedPaths).Count | Should-BeGreaterThan 0
            foreach ($resolvedPath in $resolvedPaths) {
                $resolvedPath | Should-BeLikeString "$TestDrive*"
            }
        }

        AfterEach {
            InModuleScope ElvUI -Parameters @{ Path = $script:originalDefaultPath } {
                param($Path)
                $script:WoWDefaultPath = $Path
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
