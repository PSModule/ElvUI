<#
    .SYNOPSIS
    Examples of how to use the ElvUI module.
#>

# Import the module
Import-Module -Name ElvUI

# Update ElvUI in every installed game version (Retail, Classic, Classic Era, Forever)
Update-ElvUI

# Force reinstall even if already up to date
Update-ElvUI -Force

# Install ElvUI fresh in every installed game version
Install-ElvUI

# Update ElvUI only in WoW: Forever
Update-ElvUI -Flavor Forever

# Target a specific WoW installation and several game versions
Update-ElvUI -WoWPath 'D:\Games\World of Warcraft' -Flavor Retail, Classic
