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
        Get-WoWAddOnsPath

        Returns the AddOns folder of each game version that is installed in the default location.

        .EXAMPLE
        Get-WoWAddOnsPath -WoWPath 'D:\Games\World of Warcraft' -Flavor Forever

        Returns the Forever AddOns folder under a custom installation folder.

        .OUTPUTS
        PSCustomObject
    #>
    [OutputType([PSCustomObject])]
    [CmdletBinding()]
    param(
        # Path to the World of Warcraft installation folder. The default is the Battle.net installer default:
        # 'C:\Program Files (x86)\World of Warcraft' on Windows and '/Applications/World of Warcraft' on macOS.
        [Parameter()]
        [string] $WoWPath = $script:WoWDefaultPath,

        # Game versions to resolve. 'Auto' selects all installed game versions.
        [Parameter()]
        [string[]] $Flavor = 'Auto'
    )

    if ($Flavor -contains 'Auto') {
        if ($Flavor.Count -gt 1) {
            throw "Flavor 'Auto' cannot be combined with other game versions."
        }
        $selected = foreach ($name in $script:WoWFlavors.Keys) {
            $gamePath = Join-Path -Path $WoWPath -ChildPath $script:WoWFlavors[$name]
            if (Test-Path -LiteralPath $gamePath -PathType Container) {
                $name
            }
        }
        if (-not $selected) {
            $folders = $script:WoWFlavors.Values -join ', '
            throw "No World of Warcraft game version found in '$WoWPath'. Expected one of these folders: $folders."
        }
    } else {
        $selected = $Flavor | Select-Object -Unique
    }

    foreach ($name in $selected) {
        if (-not $script:WoWFlavors.Contains($name)) {
            throw "Unknown game version '$name'. Valid values: Auto, $($script:WoWFlavors.Keys -join ', ')."
        }
        $gamePath = Join-Path -Path $WoWPath -ChildPath $script:WoWFlavors[$name]
        if (-not (Test-Path -LiteralPath $gamePath -PathType Container)) {
            throw "Game version '$name' is not installed. Folder not found: $gamePath"
        }
        [PSCustomObject]@{
            Flavor     = $name
            AddOnsPath = Join-Path -Path $gamePath -ChildPath 'Interface' | Join-Path -ChildPath 'AddOns'
        }
    }
}
