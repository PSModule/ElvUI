# Maps each game version name to its folder in the World of Warcraft installation folder.
# To support a new game version, add it here. Validation and tab completion use this table.
$script:WoWFlavors = [ordered]@{
    Retail     = '_retail_'
    Classic    = '_classic_'
    ClassicEra = '_classic_era_'
    Forever    = '_forever_'
}
