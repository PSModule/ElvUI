function Get-WoWDefaultPath {
    <#
        .SYNOPSIS
        Gets the default World of Warcraft installation folder.

        .DESCRIPTION
        Returns the folder that the Battle.net installer uses by default:
        '/Applications/World of Warcraft' on macOS and 'C:\Program Files (x86)\World of Warcraft' on other platforms.

        .EXAMPLE
        Get-WoWDefaultPath

        Returns 'C:\Program Files (x86)\World of Warcraft' on Windows.

        .INPUTS
        None

        You can't pipe objects to Get-WoWDefaultPath.

        .OUTPUTS
        System.String

        The default World of Warcraft installation folder.

        .LINK
        https://psmodule.io/ElvUI/Functions/Install-ElvUI/

        .LINK
        https://psmodule.io/ElvUI/Functions/Update-ElvUI/
    #>
    [OutputType([System.String])]
    [CmdletBinding()]
    param()

    if ($IsMacOS) {
        '/Applications/World of Warcraft'
    } else {
        'C:\Program Files (x86)\World of Warcraft'
    }
}