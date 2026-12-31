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

Describe 'Update-ElvUI' {
    It 'Should throw when WoW path does not exist' {
        { Update-ElvUI -WoWPath 'TestDrive:\NonExistent' } | Should-Throw
    }

    Context 'Game version selection' {
        BeforeAll {
            # The module-owned Tukui API and download functions return a local package, so the real update runs offline.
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
                    [hashtable] $InstalledVersion
                )
                $wowPath = Join-Path -Path $TestDrive -ChildPath ([guid]::NewGuid().ToString('N'))
                foreach ($folder in $InstalledVersion.Keys) {
                    $elvuiPath = Join-Path -Path $wowPath -ChildPath "$folder\Interface\AddOns\ElvUI"
                    $null = New-Item -ItemType Directory -Path $elvuiPath
                    Set-Content -Path (Join-Path -Path $elvuiPath -ChildPath 'ElvUI.toc') -Value "## Version: v$($InstalledVersion[$folder])"
                    Set-Content -Path (Join-Path -Path $elvuiPath -ChildPath 'marker.txt') -Value 'not replaced'
                }
                $wowPath
            }

            function Get-TestInstalledVersion {
                param(
                    [string] $WoWPath,
                    [string] $GameFolder
                )
                $toc = Get-Content -LiteralPath (Join-Path -Path $WoWPath -ChildPath "$GameFolder\Interface\AddOns\ElvUI\ElvUI.toc") -Raw
                ($toc -replace '## Version: v', '').Trim()
            }
        }

        It 'Updates only the installed game versions that are out of date when no Flavor is given' {
            $wowPath = New-TestWoWFolder -InstalledVersion @{ '_retail_' = '16.05'; '_forever_' = '15.00' }

            Update-ElvUI -WoWPath $wowPath

            Get-TestInstalledVersion -WoWPath $wowPath -GameFolder '_forever_' | Should-Be '16.05'
            Test-Path -LiteralPath (Join-Path -Path $wowPath -ChildPath '_retail_\Interface\AddOns\ElvUI\marker.txt') | Should-BeTrue
        }

        It 'Updates only Forever when Flavor is Forever' {
            $wowPath = New-TestWoWFolder -InstalledVersion @{ '_retail_' = '15.00'; '_forever_' = '15.00' }

            Update-ElvUI -WoWPath $wowPath -Flavor Forever

            Get-TestInstalledVersion -WoWPath $wowPath -GameFolder '_forever_' | Should-Be '16.05'
            Get-TestInstalledVersion -WoWPath $wowPath -GameFolder '_retail_' | Should-Be '15.00'
        }

        It 'Reinstalls a game version that is up to date with -Force' {
            $wowPath = New-TestWoWFolder -InstalledVersion @{ '_forever_' = '16.05' }

            Update-ElvUI -WoWPath $wowPath -Flavor Forever -Force

            Test-Path -LiteralPath (Join-Path -Path $wowPath -ChildPath '_forever_\Interface\AddOns\ElvUI\marker.txt') | Should-BeFalse
            Get-TestInstalledVersion -WoWPath $wowPath -GameFolder '_forever_' | Should-Be '16.05'
        }

        It 'Changes nothing with -WhatIf' {
            $wowPath = New-TestWoWFolder -InstalledVersion @{ '_forever_' = '15.00' }

            Update-ElvUI -WoWPath $wowPath -WhatIf

            Get-TestInstalledVersion -WoWPath $wowPath -GameFolder '_forever_' | Should-Be '15.00'
            Test-Path -LiteralPath (Join-Path -Path $wowPath -ChildPath '_forever_\Interface\AddOns\ElvUI\marker.txt') | Should-BeTrue
        }

        It 'Throws when the given game version is not installed' {
            $wowPath = New-TestWoWFolder -InstalledVersion @{ '_retail_' = '15.00' }

            { Update-ElvUI -WoWPath $wowPath -Flavor Forever } | Should-Throw -ExceptionMessage "*'Forever' is not installed*-WoWPath*"
        }

        It 'Completes Flavor with Auto and only the installed game versions' {
            $wowPath = New-TestWoWFolder -InstalledVersion @{ '_classic_era_' = '15.00' }
            $line = "Update-ElvUI -WoWPath '$wowPath' -Flavor "

            $completion = TabExpansion2 -inputScript $line -cursorColumn $line.Length

            Should-BeCollection -Actual @($completion.CompletionMatches.CompletionText) -Expected @('Auto', 'ClassicEra')
        }
    }
}
