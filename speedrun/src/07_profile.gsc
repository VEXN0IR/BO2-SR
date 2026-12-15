
// ---------------------------------------------------------------- perma-perks, bank, fridge
// 2.2: the same as the PC Easter egg timer ZWR links (HuthTV's T6EE 6.4, upgrades_bank / player_rig_fridge), so
// console and PC runs start alike:
// - Perma-perks: at every load (a new match or any restart) every upgrade is put in, all but Insta-Kill, which is
//   taken out (T6EE sets pers_insta_kill to 0). Classic mode only (14 upgrades on TranZit, Die Rise and Buried).
//   During the match nothing is protected: the game's own rules take an upgrade away and give it back, as on PC.
//   (2.1 and older followed B2OP's high-round rule instead: no top-up on a round-1 restart.)
// - Bank: full (250,000), every load.
// - Fridge: the PC timer's default gun for the map, every load (TranZit: the upgraded RPG, Die Rise: SVU, Buried
//   solo: the upgraded MTAR with MMS, Buried co-op: MP5). The console has no chat command to pick another.
// Where the offline profile doesn't keep the stats (read back right after writing), the game's check is steered
// by the stats it counts in memory (self.pers - the same numbers vanilla adds to and zeroes), so losing and
// re-earning still work the vanilla way (sr_perma_steer), each player with their own. Where the profile holds
// them, the two are always equal and the steering changes nothing.
// Note: this writes the offline profile's perma-perk stats, as farming would.
sr_perma_perks()
{
    self endon( "disconnect" );

    if ( !isdefined( level.pers_upgrades ) || !isdefined( level.pers_upgrades_keys ) || !maps\mp\zombies\_zm_pers_upgrades::is_pers_system_active() )
        return;

    sr_perma_table();

    // what this load gives: every upgrade's own target, Insta-Kill's stats 0 (T6EE upgrades_bank)
    vals = [];

    for ( n = 0; n < level.sr_pp_names.size; n++ )
    {
        if ( sr_perma_is_insta( n ) )
            vals[n] = 0;
        else if ( isdefined( level.sr_pp_want[n] ) )
            vals[n] = level.sr_pp_want[n];
        else
            vals[n] = self sr_perma_stat( n );
    }

    self.sr_pp_vals = vals;
    wait 0.5;
    kept = 1;

    for ( n = 0; n < level.sr_pp_names.size; n++ )
    {
        name = level.sr_pp_names[n];

        if ( self maps\mp\zombies\_zm_stats::get_global_stat( name ) != vals[n] )
            self maps\mp\zombies\_zm_stats::set_global_stat( name, vals[n] );

        self.pers[name] = vals[n];
        self.stats_this_frame[name] = 1;

        if ( self maps\mp\zombies\_zm_stats::get_global_stat( name ) != vals[n] )
            kept = 0;
    }

    self.sr_pp_ready = 1;
    self.pers_upgrade_force_test = 1;

    // one steering thread for everyone (the game's targets are shared by all players)
    if ( !sr_true( level.sr_pp_steering ) )
    {
        level.sr_pp_steering = 1;
        level thread sr_perma_steer();
    }

    held = sr_perma_held( vals );
    total = level.pers_upgrades_keys.size;
    flag_wait( "initial_blackscreen_passed" );

    self iprintln( "BO2-SR: perma-perks " + held + "/" + total + " - all but Insta-Kill, as the PC timer gives" );
    sr_log( "PERMA", "PC " + held + "/" + total );

    if ( !kept )
        self iprintln( "BO2-SR: this profile doesn't hold the stats - BO2-SR keeps them for the match" );
}

// every perma-perk stat the map registers, in registration order (the same on every load of a map)
sr_perma_table()
{
    if ( isdefined( level.sr_pp_names ) )
        return;

    level.sr_pp_names = [];
    level.sr_pp_want = [];
    level.sr_pp_key = [];
    level.sr_pp_idx = [];

    for ( k = 0; k < level.pers_upgrades_keys.size; k++ )
    {
        key = level.pers_upgrades_keys[k];

        for ( i = 0; i < level.pers_upgrades[key].stat_names.size; i++ )
        {
            n = level.sr_pp_names.size;
            level.sr_pp_names[n] = level.pers_upgrades[key].stat_names[i];
            level.sr_pp_want[n] = level.pers_upgrades[key].stat_desired_values[i];
            level.sr_pp_key[n] = key;
            level.sr_pp_idx[n] = i;
        }
    }
}

// Insta-Kill's upgrade (the PC timer leaves it out)
sr_perma_is_insta( n )
{
    return level.sr_pp_key[n] == "insta_kill" || issubstr( tolower( level.sr_pp_names[n] ), "insta_kill" );
}

// the stat as the game counts it this match (self.pers: what vanilla adds to and zeroes)
sr_perma_stat( n )
{
    name = level.sr_pp_names[n];

    if ( isdefined( self.pers[name] ) )
        return self.pers[name];

    return self maps\mp\zombies\_zm_stats::get_global_stat( name );
}

// how many upgrades these stats give
sr_perma_held( vals )
{
    held = 0;

    for ( k = 0; k < level.pers_upgrades_keys.size; k++ )
    {
        ok = 1;

        for ( n = 0; n < level.sr_pp_names.size; n++ )
        {
            if ( level.sr_pp_key[n] == level.pers_upgrades_keys[k] && isdefined( level.sr_pp_want[n] ) && vals[n] < level.sr_pp_want[n] )
                ok = 0;
        }

        held = held + ok;
    }

    return held;
}

// Right before a restart (sr_restart_mark): the stats as they are now, or what this load was about to give
sr_perma_save()
{
    if ( !isdefined( self.sr_pp_vals ) || !isdefined( level.sr_pp_names ) )
        return;

    s = level.sr_map + " " + level.sr_attempt;

    for ( n = 0; n < level.sr_pp_names.size; n++ )
    {
        if ( sr_true( self.sr_pp_ready ) )
            s = s + " " + self sr_perma_stat( n );
        else
            s = s + " " + self.sr_pp_vals[n];
    }

    setdvar( "sr_pp" + self getentitynumber(), s );
}

// the stats saved by the restart that loaded this match (same map, the attempt just before) - read once
sr_perma_carried()
{
    d = "sr_pp" + self getentitynumber();
    t = strtok( getdvar( d ), " " );
    setdvar( d, "" );

    if ( t.size != level.sr_pp_names.size + 2 || t[0] != level.sr_map || t[1] != "" + ( level.sr_attempt - 1 ) )
        return undefined;           // nothing saved (a restart during the loading screen): a new match

    v = [];

    for ( n = 0; n < level.sr_pp_names.size; n++ )
        v[n] = int( t[n + 2] );

    return v;
}

// The game gives an upgrade when a player's profile stat >= its target, and takes it away when the stat drops
// below. The targets are shared by every player. Each target is set so the check gives every player the answer
// their own self.pers gives against the game's own target: above the profile stat of everyone who must not have
// it, at most the profile stat of everyone who must. Where the profiles hold the stats, self.pers and the profile
// are the same number and every target stays the game's own. In co-op on profiles that don't, if no target can
// satisfy everyone (rare: the numbers cross), the safe side wins - nobody keeps an upgrade they lost - and the
// corner says so once.
sr_perma_steer()
{
    level endon( "end_game" );

    for (;;)
    {
        players = getplayers();
        changed = 0;

        for ( n = 0; n < level.sr_pp_names.size; n++ )
        {
            w = level.sr_pp_want[n];

            if ( !isdefined( w ) )
                continue;

            lo = undefined;
            hi = undefined;

            for ( i = 0; i < players.size; i++ )
            {
                if ( !sr_true( players[i].sr_pp_ready ) )
                    continue;

                h = players[i] maps\mp\zombies\_zm_stats::get_global_stat( level.sr_pp_names[n] );

                if ( players[i] sr_perma_stat( n ) >= w )
                {
                    if ( !isdefined( hi ) || h < hi )
                        hi = h;             // must pass: target <= h
                }
                else if ( !isdefined( lo ) || h + 1 > lo )
                    lo = h + 1;             // must fail: target > h
            }

            t = w;

            if ( isdefined( lo ) && t < lo )
                t = lo;

            if ( isdefined( hi ) && t > hi )
                t = hi;

            if ( isdefined( lo ) && isdefined( hi ) && lo > hi )
            {
                t = lo;
                sr_perma_clash();
            }

            if ( level.pers_upgrades[level.sr_pp_key[n]].stat_desired_values[level.sr_pp_idx[n]] != t )
            {
                level.pers_upgrades[level.sr_pp_key[n]].stat_desired_values[level.sr_pp_idx[n]] = t;
                changed = 1;
            }
        }

        if ( changed )
        {
            for ( i = 0; i < players.size; i++ )
                players[i].pers_upgrade_force_test = 1;
        }

        wait 0.05;
    }
}

sr_perma_clash()
{
    if ( sr_true( level.sr_pp_clash ) )
        return;

    level.sr_pp_clash = 1;
    iprintln( "BO2-SR: co-op perma-perks clash on these profiles - nobody keeps one they lost" );
    sr_log( "PERMA", "CLASH" );
}

// Bank: offline the game empties it at every connect (_zm_banking: account_value = 0 when not online), and on
// TranZit the bank only starts after the intro (start_zombie_round_logic) - so wait for it, then fill it.
// In thousands: 250 = 250,000 points, the most it holds.
sr_bank()
{
    self endon( "disconnect" );

    if ( sessionmodeisonlinegame() || !maps\mp\zombies\_zm_utility::is_classic() )
        return;

    for ( t = 0; !isdefined( level.bank_account_max ); t++ )
    {
        if ( t > 1200 )
            return;                         // no bank on this map (2 minutes)

        wait 0.1;
    }

    v = level.sr.bank;

    if ( v > level.bank_account_max )
        v = level.bank_account_max;

    if ( !isdefined( self.account_value ) || self.account_value < v )
    {
        self.account_value = v;
        self maps\mp\zombies\_zm_stats::set_map_stat( "depositBox", v, level.banking_map );
    }
}

// Fridge: offline the game keeps the stored gun in self.stored_weapon_data (_zm_weapon_locker). 2.2: the PC timer's
// default gun for the map at every load, full ammo - the same fields get_player_weapondata makes.
sr_fridge_gun()
{
    switch ( level.script )
    {
        case "zm_transit":
            return "usrpg_upgraded_zm";
        case "zm_highrise":
            return "svu_zm";
        case "zm_buried":
            if ( sr_humans() <= 1 )
                return "tar21_upgraded_zm+mms";

            return "mp5k_zm";
    }

    return "";
}

sr_fridge()
{
    self endon( "disconnect" );

    if ( !maps\mp\zombies\_zm_utility::is_classic() )
        return;

    // on TranZit the fridge only starts after the intro, like the bank
    for ( t = 0; !isdefined( level.weapon_locker_online ); t++ )
    {
        if ( t > 1200 )
            return;

        wait 0.1;
    }

    name = sr_fridge_gun();

    if ( level.weapon_locker_online || name == "" )
        return;

    data = [];
    data["name"] = name;
    data["dw_name"] = weapondualwieldweaponname( name );
    data["alt_name"] = weaponaltweaponname( name );
    data["clip"] = weaponclipsize( name );
    data["stock"] = weaponmaxammo( name );
    data["fuel"] = 0;
    data["heat"] = 0;
    data["overheat"] = 0;
    data["lh_clip"] = 0;
    data["alt_clip"] = 0;
    data["alt_stock"] = 0;

    if ( data["dw_name"] != "none" )
        data["lh_clip"] = weaponclipsize( data["dw_name"] );

    if ( data["alt_name"] != "none" )
    {
        data["alt_clip"] = weaponclipsize( data["alt_name"] );
        data["alt_stock"] = weaponmaxammo( data["alt_name"] );
    }

    self.stored_weapon_data = data;
}
