function Get-WoWInstalledFlavor {
    <#
        .SYNOPSIS
        Gets the names of the game versions that are installed in a World of Warcraft folder.

        .DESCRIPTION
        Returns the name of each known game version (for example 'Retail' or 'Forever') that has a game folder
        in the World of Warcraft installation folder. Returns nothing when the folder does not exist or contains
        no known game folder.

        .EXAMPLE
        Get-WoWInstalledFlavor -WoWPath 'C:\Program Files (x86)\World of Warcraft'

        Returns 'Retail' and 'Forever' when the folders '_retail_' and '_forever_' exist.

        .INPUTS
        None

        You can't pipe objects to Get-WoWInstalledFlavor.

        .OUTPUTS
        System.String

        The name of each installed game version.

        .LINK
        https://psmodule.io/ElvUI/Functions/Install-ElvUI/

        .LINK
        https://psmodule.io/ElvUI/Functions/Update-ElvUI/
    #>
    [OutputType([System.String])]
    [CmdletBinding()]
    param(
        # Path to the World of Warcraft installation folder.
        [Parameter(Mandatory)]
        [string] $WoWPath
    )

    if (-not (Test-Path -LiteralPath $WoWPath -PathType Container)) {
        return
    }

    foreach ($name in $script:WoWFlavors.Keys) {
        $gamePath = Join-Path -Path $WoWPath -ChildPath $script:WoWFlavors[$name]
        if (Test-Path -LiteralPath $gamePath -PathType Container) {
            $name
        }
    }
}