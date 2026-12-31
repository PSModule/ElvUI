function Save-TukuiAddonArchive {
    <#
        .SYNOPSIS
        Downloads a Tukui addon archive to a file.

        .DESCRIPTION
        Downloads the ZIP archive at the given Tukui download URL and saves it to the given file path.
        This is the only function in the module that downloads an addon archive.

        .EXAMPLE
        Save-TukuiAddonArchive -Uri $addon.DownloadUrl -Path 'C:\Temp\elvui.zip'

        Downloads the addon archive to C:\Temp\elvui.zip.

        .INPUTS
        None

        You can't pipe objects to Save-TukuiAddonArchive.

        .OUTPUTS
        System.Void

        This function does not return output.

        .LINK
        https://psmodule.io/ElvUI/Functions/Install-ElvUI/

        .LINK
        https://psmodule.io/ElvUI/Functions/Update-ElvUI/
    #>
    [OutputType([System.Void])]
    [CmdletBinding(SupportsShouldProcess)]
    param(
        # The download URL of the addon archive.
        [Parameter(Mandatory)]
        [string] $Uri,

        # The file path to save the archive to.
        [Parameter(Mandatory)]
        [string] $Path
    )

    if ($PSCmdlet.ShouldProcess($Path, "Download $Uri")) {
        Invoke-WebRequest -Uri $Uri -OutFile $Path -ErrorAction Stop
    }
}