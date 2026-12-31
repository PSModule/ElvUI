# ElvUI

A PowerShell module for installing and updating the [ElvUI](https://www.tukui.org/elvui) addon
for [World of Warcraft](https://worldofwarcraft.blizzard.com/).

## Prerequisites

- Windows PowerShell 5.1 or PowerShell 7+
- A World of Warcraft installation
- The [PSModule framework](https://github.com/PSModule/Process-PSModule) for building, testing and publishing the module.

## Installation

To install the module from the PowerShell Gallery:

```powershell
# PowerShell 7.4+ (Install-PSResource is built-in)
Install-PSResource -Name ElvUI
Import-Module -Name ElvUI

# Windows PowerShell 5.1 (use Install-Module instead)
Install-Module -Name ElvUI -Scope CurrentUser
Import-Module -Name ElvUI
```

## Usage

### Update ElvUI to the latest version

```powershell
Update-ElvUI
```

By default, the module finds every game version that is installed in the World of Warcraft folder
(for example Retail and WoW: Forever) and installs or updates ElvUI in each of them.
The default folder is the Battle.net installer default: `C:\Program Files (x86)\World of Warcraft` on Windows
and `/Applications/World of Warcraft` on macOS. Use `-WoWPath` for a different folder.

### Force reinstall even if already up to date

```powershell
Update-ElvUI -Force
```

### Install ElvUI fresh

```powershell
Install-ElvUI
```

### Target specific game versions

Use `-Flavor` to select one or more game versions. You do not have to know the game folder names.
Tab completion for `-Flavor` shows `Auto` and only the game versions that are installed in `-WoWPath`.

| Flavor       | Game version                     | Game folder      |
|--------------|----------------------------------|------------------|
| `Auto`       | All installed game versions      | (default)        |
| `Retail`     | World of Warcraft                | `_retail_`       |
| `Classic`    | Classic progression realms       | `_classic_`      |
| `ClassicEra` | Classic Era                      | `_classic_era_`  |
| `Forever`    | WoW: Forever                     | `_forever_`      |

```powershell
Update-ElvUI -Flavor Forever
Install-ElvUI -WoWPath 'D:\Games\World of Warcraft' -Flavor Retail, ClassicEra
```

### Find more examples

To find more examples of how to use the module, please refer to the [examples](examples) folder.

You can also use `Get-Command -Module ElvUI` to list available commands,
and `Get-Help -Examples <CommandName>` to see usage examples for each.

## Contributing

Coder or not, you can contribute to the project! We welcome all contributions.

### For Users

If you don't code, you still sit on valuable information that can make this project even better. If you experience that the
product does unexpected things, throw errors or is missing functionality, you can help by submitting bugs and feature requests.
Please see the issues tab on this project and submit a new issue that matches your needs.

### For Developers

If you do code, we'd love to have your contributions. Please read the [Contribution guidelines](CONTRIBUTING.md) for more information.
You can either help by picking up an existing issue or submit a new one if you have an idea for a new feature or improvement.
