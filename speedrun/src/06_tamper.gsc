
// ---------------------------------------------------------------- tamper watch (every 0.5 s)
// Vanilla values checked always: sv_cheats 0, timescale 1, player_sustainAmmo 0, zombie_cheat 0. (Gravity is
// watched for changes instead: 1.0's fixed 800 for g_gravity flagged clean consoles - BO2 calls it bg_gravity.)
// Every other watched dvar must keep the value it had when the match started; that value goes into the dvar
// fingerprint on the HUD (FP ...-XXXX), so a dvar changed before the match shows as a different fingerprint than
// a clean console's. God mode, noclip/ufo, a changed attempt counter, and the loader's checks (unverified or extra
// scripts) flag too. demigod / ufo / noclip / god need sv_cheats, so they also trip ERR_SV_CHEATS.
sr_watched_dvars()
{
    d = [];
    d[d.size] = "g_speed";
    d[d.size] = "g_gravity";
    d[d.size] = "bg_gravity";
    d[d.size] = "jump_height";
    d[d.size] = "player_sustainAmmo";
    d[d.size] = "player_sprintUnlimited";
    d[d.size] = "player_clipSizeMultiplier";
    d[d.size] = "player_meleeRange";
    d[d.size] = "perk_weapReloadMultiplier";
    d[d.size] = "perk_weapRateMultiplier";
    d[d.size] = "bg_fallDamageMinHeight";
    d[d.size] = "bg_fallDamageMaxHeight";
    d[d.size] = "g_knockback";
    d[d.size] = "timescale";
    d[d.size] = "player_backSpeedScale";        // 2.2: the PC timer's tracked dvars (T6EE tracked_dvars.md)
    d[d.size] = "player_strafeSpeedScale";
    d[d.size] = "cg_weaponCycleDelay";
    return d;
}

// 2.2: the vanilla values the PC Easter egg timer insists on (T6EE run_anticheat); the console can't change FOV,
// so its cg_fov checks have no console part
sr_vanilla_values()
{
    v = [];
    v["bg_gravity"] = 800;
    v["g_speed"] = 190;
    v["player_backSpeedScale"] = 0.7;
    v["player_strafeSpeedScale"] = 0.8;
    v["player_sprintUnlimited"] = 0;
    v["cg_weaponCycleDelay"] = 0;
    return v;
}

sr_dvar_fingerprint( dvars )
{
    h = 7;

    foreach ( name in dvars )
    {
        v = int( getdvarfloat( name ) * 100 );

        if ( v < 0 )
            v = 0 - v + 1;

        h = ( h * 31 + v % 65521 ) % 65521;
    }

    return h;
}

sr_tamper_watch()
{
    level endon( "end_game" );
    dvars = sr_watched_dvars();
    vanilla = sr_vanilla_values();
    base = [];

    for ( i = 0; i < dvars.size; i++ )
        base[i] = getdvar( dvars[i] );

    if ( level.sr_ldr && level.sr_self != "V" )
        sr_tamper( "ERR_UNVERIFIED_GSC" );

    if ( level.sr_ldr && level.sr_extra > 0 )
        sr_tamper( "ERR_EXTRA_GSC" );

    for (;;)
    {
        if ( getdvarint( "sv_cheats" ) != 0 )
            sr_tamper( "ERR_SV_CHEATS" );

        if ( getdvarfloat( "timescale" ) != 1 )
            sr_tamper( "ERR_TIMESCALE" );

        if ( getdvarint( "player_sustainAmmo" ) != 0 )
            sr_tamper( "ERR_SUSTAIN_AMMO" );

        if ( getdvarint( "zombie_cheat" ) > 0 )
            sr_tamper( "ERR_ZOMBIE_CHEAT" );

        if ( getdvarint( "sr_attempts" ) != level.sr_attempt )
            sr_tamper( "ERR_ATTEMPTS" );

        foreach ( name, want in vanilla )
        {
            if ( getdvar( name ) != "" && abs( getdvarfloat( name ) - want ) > 0.001 )
                sr_tamper( "ERR_DVAR_" + sr_upper( name ) );
        }

        for ( i = 0; i < dvars.size; i++ )
        {
            if ( getdvar( dvars[i] ) != base[i] )
            {
                sr_tamper( "ERR_DVAR_" + sr_upper( dvars[i] ) );
                base[i] = getdvar( dvars[i] );
            }
        }

        players = getplayers();

        foreach ( p in players )
        {
            if ( isgodmode( p ) )
                sr_tamper( "ERR_GODMODE" );

            if ( p isinmovemode( "ufo", "noclip" ) )       // true or false, as _zm_transit_bus and _zm use it
                sr_tamper( "ERR_NOCLIP" );
        }

        wait 0.5;
    }
}

sr_tamper( why )
{
    if ( issubstr( level.sr_reasons, why ) )
        return;

    first = !level.sr_flagged;
    level.sr_flagged = 1;

    if ( level.sr_reasons == "" )
        level.sr_reasons = why;
    else
        level.sr_reasons = level.sr_reasons + "+" + why;

    sr_session_mutate();
    sr_hud_refresh();
    sr_log( "FLAG", why );
    // 2.2: never silent - every new reason in big red letters as well as on the HUD (red timer, title, line)
    iprintlnbold( "^1RUN FLAGGED: " + why );
}

// 2.2: tools that let a PC change the console's memory while it plays. PaP Loader 1.4.2 answers ENVQ in the dvar
// sr_env with the modules loaded from its list: JRPC2 / XRPC / XDRPC (remote memory plugins) flag the run;
// xbdm (the debug monitor: a PC on the network can read and write memory with it) shows a warning and goes into
// the signed log, so the board decides. An older loader doesn't answer: nothing is said.
sr_env_check()
{
    level endon( "end_game" );
    flag_wait( "initial_blackscreen_passed" );
    wait 1;
    setdvar( "sr_env", "" );
    sr_log( "ENVQ", "" );
    env = getdvar( "sr_env" );

    if ( env == "" || env == "-" )
        return;

    sr_log( "ENV", env );
    mods = strtok( env, "," );

    foreach ( m in mods )
    {
        if ( m == "xbdm" )
        {
            level.sr_xbdm = 1;
            iprintlnbold( "^3XBDM is loaded: a PC on your network can change memory" );
            iprintln( "BO2-SR: xbdm noted in the signed log - turn it off for record runs" );
        }
        else
            sr_tamper( "ERR_REMOTE_MEMORY_" + sr_upper( m ) );
    }
}
