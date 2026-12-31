function Update-ElvUI {
    <#
        .SYNOPSIS
        Updates the ElvUI addon to the latest version.

        .DESCRIPTION
        For each selected World of Warcraft game version, checks the installed ElvUI version
        against the latest available version from the Tukui API. If an update is available
        (or -Force is used), downloads and installs the new version. If ElvUI is not installed
        in a game version, performs a fresh install.

        By default (-Flavor Auto), every game version that is installed in the World of Warcraft
        folder is updated. Use -Flavor to select game versions.

        .EXAMPLE
        Update-ElvUI

        Updates ElvUI in every installed game version, for example Retail and Forever.

        .EXAMPLE
        Update-ElvUI -Flavor Forever

        Updates ElvUI only in WoW: Forever.

        .EXAMPLE
        Update-ElvUI -WoWPath 'D:\Games\World of Warcraft' -Flavor Retail, Classic

        Updates ElvUI in Retail and Classic, using a custom WoW installation path.

        .EXAMPLE
        Update-ElvUI -Force

        Reinstalls ElvUI in every installed game version, even if the installed version matches the latest.

        .INPUTS
        None

        You can't pipe objects to Update-ElvUI.

        .OUTPUTS
        System.Void

        This command does not return output.

        .LINK
        https://psmodule.io/ElvUI/Functions/Update-ElvUI/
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
        [string[]] $Flavor = 'Auto',

        # Force reinstall even if the installed version matches the latest.
        [Parameter()]
        [switch] $Force
    )

    $targets = Get-WoWAddOnsPath -WoWPath $WoWPath -Flavor $Flavor

    $addon = Get-TukuiAddon -Name elvui
    Write-Verbose "Latest ElvUI version: $($addon.Version)"

    foreach ($target in $targets) {
        $prefix = "[$($target.Flavor)]"
        $installedVersion = Get-TukuiInstalledVersion -AddOnsPath $target.AddOnsPath -Name elvui

        if ($installedVersion) {
            Write-Verbose "$prefix Installed version: $installedVersion"
        } else {
            Write-Verbose "$prefix No existing ElvUI installation detected. Installing fresh."
        }

        # Compare versions to prevent unintentional downgrades
        $installedVer = $null
        $latestVer = $null
        $canParseInstalled = [version]::TryParse($installedVersion, [ref]$installedVer)
        $canParseLatest = [version]::TryParse($addon.Version, [ref]$latestVer)
        $canCompareVersions = $installedVersion -and $canParseInstalled -and $canParseLatest

        if ($canCompareVersions -and $installedVer -gt $latestVer -and -not $Force) {
            Write-Verbose "$prefix Installed version ($installedVersion) is newer than latest ($($addon.Version)). Use -Force to reinstall."
            continue
        }

        if ($installedVersion -eq $addon.Version -and -not $Force) {
            Write-Verbose "$prefix ElvUI is already up to date. Use -Force to reinstall."
            continue
        }

        if (-not $canCompareVersions -and $installedVersion -and -not $Force) {
            $msg = "$prefix Cannot compare version formats (installed: '$installedVersion',"
            $msg += " latest: '$($addon.Version)'). Use -Force to proceed."
            Write-Verbose $msg
            continue
        }

        if ($installedVersion -eq $addon.Version) {
            Write-Verbose "$prefix Forcing reinstall of $($addon.Version) ..."
        } elseif ($canCompareVersions -and $installedVer -gt $latestVer) {
            Write-Verbose "$prefix Forcing reinstall — installed ($installedVersion) is newer than latest ($($addon.Version))."
        } elseif (-not $canCompareVersions -and $installedVersion) {
            Write-Verbose "$prefix Forcing install — cannot compare versions (installed: '$installedVersion')."
        } elseif ($installedVersion) {
            Write-Verbose "$prefix Updating from $installedVersion to $($addon.Version) ..."
        }

        if ($PSCmdlet.ShouldProcess($target.AddOnsPath, "Install $($addon.Name) $($addon.Version) for $($target.Flavor)")) {
            Install-TukuiAddon -AddOnsPath $target.AddOnsPath -Addon $addon
        }
    }
}
