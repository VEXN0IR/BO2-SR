
// ---------------------------------------------------------------- timer and auto-splits
// The HUD is up from the moment the map opens (sr_hud_boot); the timer counts on its own (settenthstimerup) in a
// fresh element: no text per frame. Splits and the final time are text.
// 2.2: start and stop exactly where the PC Easter egg timer ZWR links (HuthTV's T6EE 6.4) does, so console and PC
// times compare 1:1: the start is when the players get control (initial_blackscreen_passed), on Mob of the Dead
// 0.45 s after a player's afterlife vision first comes on if that is sooner. Stops: sr_main_quest_watch.
sr_timer_start()
{
    if ( level.script == "zm_prison" )
        level thread sr_start_afterlife();

    flag_wait( "initial_blackscreen_passed" );
    sr_hud_init();

    if ( !isdefined( level.sr_t0 ) )
        level.sr_t0 = gettime();

    sr_timer_show_running();
    sr_verify_flash();                          // the build and its hash in big letters, as the PC timer does
}

// T6EE mob_start_check: the first player in afterlife vision, + 0.45 s, before the black screen ends
sr_start_afterlife()
{
    level endon( "end_game" );
    flag_wait( "initial_players_connected" );

    while ( !isdefined( level.sr_t0 ) && !flag( "initial_blackscreen_passed" ) )
    {
        foreach ( p in getplayers() )
        {
            if ( isdefined( p.afterlife_visionset ) && p.afterlife_visionset == 1 )
            {
                wait 0.45;

                if ( !isdefined( level.sr_t0 ) )
                    level.sr_t0 = gettime();

                return;
            }
        }

        wait 0.05;
    }
}

sr_fmt( ms )
{
    m = int( ms / 60000 );
    s = int( ( ms % 60000 ) / 1000 );
    t = int( ( ms % 1000 ) / 100 );
    text = m + ":";

    if ( s < 10 )
        text = text + "0";

    return text + s + "." + t;
}

sr_split( label )
{
    if ( !isdefined( level.sr_t0 ) || level.sr_done )
        return;

    level.sr_splits++;
    n = level.sr_split_names.size;
    ms = sr_now() - level.sr_t0;
    level.sr_split_names[n] = sr_name( label );
    level.sr_split_times[n] = sr_fmt( ms );
    level.sr_split_seen[label] = 1;

    sr_route_mark( label );
    sr_pb_split( label, ms, n );
    level.sr_split_text = level.sr_split_names[n] + "  " + level.sr_split_times[n];
    sr_rows_draw();                             // one name and one time string per split, kept
    sr_log( "SPLIT", label );
}

// label: what the log and the PB/WR result use ("EE", "EE MAXIS", "EE RICHTOFEN", "GAME OVER"); step: the
// route's last split, shown in the split rows (2.1: the runner's step name), the label when not given
sr_freeze( label, step )
{
    if ( level.sr_done || !isdefined( level.sr_t0 ) )
        return;

    if ( !isdefined( step ) )
        step = label;

    if ( issubstr( label, "MAXIS" ) )
        sr_side_set( "maxis" );
    else if ( issubstr( label, "RICHTOFEN" ) )
        sr_side_set( "rich" );

    sr_split( step );
    level.sr_done = 1;
    level.sr_final_ms = sr_now() - level.sr_t0;
    level.sr_final_text = sr_fmt( level.sr_final_ms );
    sr_timer_show_text( level.sr_final_text );  // gold (sr_timer_color)
    sr_round_freeze();
    ev = "END";

    if ( getsubstr( label, 0, 2 ) == "EE" )
        ev = "EE";

    sr_log( ev, label + " " + level.sr_final_text );

    if ( ev == "EE" )
    {
        sr_pb_result();                         // PaP Loader 1.3.0 answered in sr_pbres during that logprint
        sr_wr_result( label );
    }

    level thread sr_verify_flash();             // the build and its hash again at the end of the run
}

// the time a split counts: now, or a fixed moment (the PC timer's Mob of the Dead showdown: its end + 2 s)
sr_now()
{
    if ( isdefined( level.sr_force_t ) )
        return level.sr_force_t;

    return gettime();
}

sr_freeze_at( label, step, t )
{
    level.sr_force_t = t;
    sr_freeze( label, step );
    level.sr_force_t = undefined;
}

sr_freeze_at_game_end()
{
    level waittill( "end_game" );

    // the PC timer's stops that come with the game's end: Origins when the game ends after Samantha is freed;
    // Mob of the Dead in co-op 2 s after the showdown (if the game ends inside those 2 s)
    if ( level.script == "zm_tomb" && flag_exists( "ee_samantha_released" ) && flag( "ee_samantha_released" ) )
        sr_freeze( "EE", "FREEDOM" );
    else if ( level.script == "zm_prison" && isdefined( level.sr_showdown_t ) )
        sr_freeze_at( "EE", "SHOWDOWN", level.sr_showdown_t + 2000 );
    else
        sr_freeze( "GAME OVER" );

    sr_log( "GAMEOVER", "" );
}

sr_splits_watch()
{
    level endon( "end_game" );
    flag_wait( "initial_blackscreen_passed" );
    level.sr_route = sr_route_for( "" );

    if ( level.sr_side != "" && level.sr_route.size > 0 )
        level.sr_route = sr_route_for( level.sr_side );

    sr_route_pos_calc();

    if ( level.sr_route.size > 0 )              // 2.1: the five Easter egg maps' routes (12_routes.gsc)
    {
        sr_routes_start();
        sr_hud_refresh();
        return;
    }

    // any other map: power, Pack-a-Punch and the stages of any sidequest the map declares
    if ( flag_exists( "power_on" ) )
        level thread sr_split_flag( "power_on", "POWER" );

    level thread sr_split_sidequest_stages();
}

sr_split_flag( f, label )
{
    level endon( "end_game" );

    if ( !flag_exists( f ) )
        return;

    flag_wait( f );
    sr_split( label );
}

// the first gun taken out of the Pack-a-Punch machine (_zm_perks: player notify "pap_taken", the same on every
// map). An upgraded gun in hand isn't enough: solo last stand hands out Mustang & Sally (m1911_upgraded_zm).
sr_pap_watch()
{
    self endon( "disconnect" );
    level endon( "end_game" );
    self waittill( "pap_taken" );

    if ( !level.sr_pap_done && level.sr_route.size == 0 )     // not a step of the Easter egg routes
    {
        level.sr_pap_done = 1;
        sr_split( "PACK-A-PUNCH" );
    }
}

// every stage of every sidequest the map declared (_zm_sidequests: "<quest>_<stage>_completed")
sr_split_sidequest_stages()
{
    if ( !isdefined( level._zombie_sidequests ) )
        return;

    quests = getarraykeys( level._zombie_sidequests );

    foreach ( q in quests )
    {
        if ( !isdefined( level._zombie_sidequests[q].stages ) )
            continue;

        stages = getarraykeys( level._zombie_sidequests[q].stages );

        foreach ( st in stages )
            level thread sr_split_notify( q + "_" + st + "_completed", sr_upper( st ) );
    }
}

sr_split_notify( n, label )
{
    level endon( "end_game" );
    level waittill( n );
    sr_split( label );
}

// main Easter egg complete -> the timer stops. One signal per map, all level flags / notifies / fields.
sr_main_quest_watch()
{
    level endon( "end_game" );
    flag_wait( "initial_blackscreen_passed" );

    // 2.2: the stops of the PC timer (T6EE 6.4 wait_for_split), polled as often as it polls them
    switch ( level.script )
    {
        case "zm_transit":                      // sq_progress FINISHED
            while ( !level.sr_done )
            {
                wait 0.05;

                if ( sr_sq( "maxis", "FINISHED" ) )
                    sr_freeze( "EE MAXIS", "LAMPS" );
                else if ( sr_sq( "rich", "FINISHED" ) )
                    sr_freeze( "EE RICHTOFEN", "4 LAMP POSTS" );
            }
            break;
        case "zm_highrise":                     // "High Maintenance": the fireball hits a player, both sides
            level waittill( "sq_fireball_hit_player" );

            if ( flag_exists( "sq_ric_tower_complete" ) && flag( "sq_ric_tower_complete" ) )
                sr_freeze( "EE RICHTOFEN", "SPIRE" );
            else
                sr_freeze( "EE MAXIS", "SPIRE" );

            break;
        case "zm_buried":                       // the sharpshooter: sq_richtofen_complete / sq_maxis_complete
            n = level waittill_any_return( "sq_richtofen_complete", "sq_maxis_complete" );

            if ( isdefined( n ) && n == "sq_maxis_complete" )
                sr_freeze( "EE MAXIS", "SHARPSHOOTERS" );
            else
                sr_freeze( "EE RICHTOFEN", "SHARPSHOOTER" );

            break;
        case "zm_prison":
            level thread sr_prison_end();
            break;
        // zm_tomb: when the game ends after Samantha is freed (sr_freeze_at_game_end)
    }
}

// Mob of the Dead: solo ends at the audio headsets (10 s after the 4 codes, when the last headset is gone);
// co-op 2 s after the showdown
sr_prison_end()
{
    level endon( "end_game" );

    if ( sr_humans() <= 1 )
    {
        level waittill_multiple( "nixie_final_386", "nixie_final_481", "nixie_final_101", "nixie_final_872" );
        wait 10;

        while ( isdefined( level.m_headphones ) )
            wait 0.05;

        sr_freeze( "EE", "AUDIO HEADSETS" );
        return;
    }

    level waittill( "showdown_over" );
    level.sr_showdown_t = gettime();
    wait 2;
    sr_freeze_at( "EE", "SHOWDOWN", level.sr_showdown_t + 2000 );
}

sr_upper( s )
{
    lower = "abcdefghijklmnopqrstuvwxyz";
    upper = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
    out = "";

    for ( i = 0; i < s.size; i++ )
    {
        c = getsubstr( s, i, i + 1 );

        for ( j = 0; j < 26; j++ )
        {
            if ( getsubstr( lower, j, j + 1 ) == c )
            {
                c = getsubstr( upper, j, j + 1 );
                break;
            }
        }

        if ( c == "_" )
            c = " ";

        out = out + c;
    }

    return out;
}
