function Install-ElvUI {
    <#
        .SYNOPSIS
        Downloads and installs ElvUI to the WoW AddOns folder.

        .DESCRIPTION
        Fetches the latest ElvUI release from the Tukui API, downloads the ZIP archive,
        and installs it to the AddOns folder of each selected World of Warcraft game version.
        Any existing ElvUI folders are removed before the new version is copied into place.

        By default (-Flavor Auto), ElvUI is installed into every game version that is
        installed in the World of Warcraft folder. Use -Flavor to select game versions.

        .EXAMPLE
        Install-ElvUI

        Installs ElvUI into every installed game version, for example Retail and Forever.

        .EXAMPLE
        Install-ElvUI -Flavor Forever

        Installs ElvUI only into WoW: Forever.

        .EXAMPLE
        Install-ElvUI -WoWPath 'D:\Games\World of Warcraft' -Flavor Retail, ClassicEra

        Installs ElvUI into Retail and Classic Era, using a custom WoW installation path.

        .INPUTS
        None

        You can't pipe objects to Install-ElvUI.

        .OUTPUTS
        System.Void

        This command does not return output.

        .LINK
        https://psmodule.io/ElvUI/Functions/Install-ElvUI/
    #>
    [OutputType([System.Void])]
    [CmdletBinding(SupportsShouldProcess)]
    param(
        # Path to the World of Warcraft installation folder. The default is the Battle.net installer default:
        # 'C:\Program Files (x86)\World of Warcraft' on Windows and '/Applications/World of Warcraft' on macOS.
        [Parameter()]
        [string] $WoWPath = (Get-WoWDefaultPath),

        # Game versions to target: Auto, Retail, Classic, ClassicEra, or Forever.
        # 'Auto' targets all installed game versions. Tab completion shows only the installed game versions.
        [Parameter()]
        [string[]] $Flavor = 'Auto'
    )

    $targets = Get-WoWAddOnsPath -WoWPath $WoWPath -Flavor $Flavor
    $addon = Get-TukuiAddon -Name elvui

    foreach ($target in $targets) {
        if ($PSCmdlet.ShouldProcess($target.AddOnsPath, "Install $($addon.Name) $($addon.Version) for $($target.Flavor)")) {
            Write-Verbose "[$($target.Flavor)] Installing $($addon.Name) $($addon.Version) ..."
            Install-TukuiAddon -AddOnsPath $target.AddOnsPath -Addon $addon
        }
    }
}
