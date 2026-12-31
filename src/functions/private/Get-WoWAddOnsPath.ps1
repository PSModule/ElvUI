function Get-WoWAddOnsPath {
    <#
        .SYNOPSIS
        Resolves the AddOns folder for each selected World of Warcraft game version.

        .DESCRIPTION
        Maps each game version name (for example 'Forever') to its game folder (for example '_forever_')
        in the World of Warcraft installation folder. Returns one object for each game version, with
        the path to its Interface\AddOns folder. The AddOns folder does not have to exist.

        With 'Auto', returns all game versions that have a game folder in the installation folder.

        .EXAMPLE
        Get-WoWAddOnsPath -WoWPath 'C:\Program Files (x86)\World of Warcraft' -Flavor Auto

        Returns the AddOns folder of each game version that is installed in the default location.

        .EXAMPLE
        Get-WoWAddOnsPath -WoWPath 'D:\Games\World of Warcraft' -Flavor Forever

        Returns the Forever AddOns folder under a custom installation folder.

        .INPUTS
        None

        You can't pipe objects to Get-WoWAddOnsPath.

        .OUTPUTS
        System.Management.Automation.PSCustomObject

        One object for each selected game version, with the properties Flavor and AddOnsPath.

        .LINK
        https://psmodule.io/ElvUI/Functions/Install-ElvUI/

        .LINK
        https://psmodule.io/ElvUI/Functions/Update-ElvUI/
    #>
    [OutputType([System.Management.Automation.PSCustomObject])]
    [CmdletBinding()]
    param(
        # Path to the World of Warcraft installation folder.
        [Parameter(Mandatory)]
        [string] $WoWPath,

        # Game versions to resolve. 'Auto' selects all installed game versions.
        [Parameter(Mandatory)]
        [string[]] $Flavor
    )

    $validNames = @('Auto') + @($script:WoWFlavors.Keys) -join ', '

    if ($Flavor -contains 'Auto') {
        if ($Flavor.Count -gt 1) {
            throw "Flavor 'Auto' cannot be combined with other game versions. Use 'Auto' alone, or list the game versions without 'Auto'."
        }
        $selected = @(Get-WoWInstalledFlavor -WoWPath $WoWPath)
        if ($selected.Count -eq 0) {
            $folders = $script:WoWFlavors.Values -join ', '
            $message = "No World of Warcraft game version found in '$WoWPath'. Expected one of these folders: $folders."
            throw "$message Use -WoWPath to select the World of Warcraft installation folder."
        }
    } else {
        $selected = foreach ($name in $Flavor) {
            $officialName = @($script:WoWFlavors.Keys) | Where-Object { $_ -eq $name }
            if (-not $officialName) {
                throw "Unknown game version '$name'. Use one of these values: $validNames."
            }
            $officialName
        }
        $selected = $selected | Select-Object -Unique
    }

    foreach ($name in $selected) {
        $gamePath = [System.IO.Path]::Combine($WoWPath, $script:WoWFlavors[$name])
        if (-not (Test-Path -LiteralPath $gamePath -PathType Container)) {
            $message = "Game version '$name' is not installed. Folder not found: $gamePath."
            throw "$message Install the game version, or use -WoWPath to select another installation folder."
        }
        [PSCustomObject]@{
            Flavor     = $name
            AddOnsPath = Join-Path -Path $gamePath -ChildPath 'Interface' | Join-Path -ChildPath 'AddOns'
        }
    }
}