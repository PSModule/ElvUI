# Maps each game version name to its folder in the World of Warcraft installation folder.
# To support a new game version, add it here and to the Flavor ValidateSet of the public commands.
$script:WoWFlavors = [ordered]@{
    Retail     = '_retail_'
    Classic    = '_classic_'
    ClassicEra = '_classic_era_'
    Forever    = '_forever_'
}
