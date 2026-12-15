
// @@PRESET-BEGIN  (build.py writes this block for each preset)
sr_preset()
{
    cfg = spawnstruct();
    cfg.id = "standard";
    cfg.perma = 1;                      // every persistent upgrade at the start of every match (TranZit, Die Rise, Buried)
    cfg.bank = 250;                     // bank in thousands of points (250 = 250,000, the most), 0 = leave it
    cfg.fridge = 1;                     // a Pack-a-Punched gun in an empty fridge (Victis maps)
    cfg.parity = 1;                     // level.onlinegame / level.rankedmatch as in an online game
    cfg.label = "";                     // extra text on the verification line
    return cfg;
}
// @@PRESET-END
