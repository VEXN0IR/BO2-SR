
// ---------------------------------------------------------------- fast restart
// 1.8: D-pad Down, Up, Down - each press within 1 s of the one before - restarts the map, any time in the
// match (1.7 wanted D-pad up + melee + aim held 1 s, only in the first 10 s: it never fired on the console).
// A press is counted when the button goes down (the D-pad is read every frame; the game itself reads it the
// same way: actionslotone = up, actionslottwo = down). A wrong press starts the sequence over. Host only in
// co-op. map_restart keeps dvars, so sr_attempts counts on; a restart on round 1 carries the perma-perks over.
sr_restart_combo()
{
    self endon( "disconnect" );
    level endon( "end_game" );
    self waittill( "spawned_player" );

    if ( getplayers().size > 1 && !self ishost() )
        return;

    step = 0;
    last = 0;
    was_up = 0;
    was_down = 0;

    for (;;)
    {
        wait 0.05;
        up = self actionslotonebuttonpressed();
        down = self actionslottwobuttonpressed();
        now = gettime();

        if ( step > 0 && now - last > 1000 )
            step = 0;                           // too slow: start over

        if ( down && !was_down )
        {
            if ( step == 0 || step == 2 )
                step++;
            else
                step = 1;                       // Down, Down: this one starts a new try

            last = now;
        }
        else if ( up && !was_up )
        {
            if ( step == 1 )
            {
                step = 2;
                last = now;
            }
            else
                step = 0;
        }

        was_up = up;
        was_down = down;

        if ( step == 3 )
        {
            iprintlnbold( "BO2-SR: restart" );
            sr_restart_mark();
            wait 0.5;
            map_restart( 0 );
            return;
        }
    }
}

// ---------------------------------------------------------------- restart detection (perma-perk rules)
// map_restart keeps dvars. Right before a restart - the combo above, or the pause menu's Restart - the round and
// every player's perma-perk stats go into dvars. The next load reads them once (sr_restart_read) and clears
// them. A load without them is a new match (started from the lobby).
sr_restart_mark()
{
    if ( sr_true( level.sr_restart_marked ) )
        return;

    level.sr_restart_marked = 1;
    r = 1;

    if ( isdefined( level.round_number ) && level.round_number > 1 )
        r = level.round_number;

    setdvar( "sr_rs", level.sr_map + " " + level.sr_attempt + " " + r );
    players = getplayers();

    for ( i = 0; i < players.size; i++ )
        players[i] sr_perma_save();

    sr_log( "RESTART", "R" + r );
    level thread sr_restart_mark_expire();
}

// a restart ends every thread: still running after this, the restart didn't happen
sr_restart_mark_expire()
{
    wait 15;
    setdvar( "sr_rs", "" );
    level.sr_restart_marked = 0;
}

// in init, once: was this load a restart of the attempt just before, on the same map - and on which round
sr_restart_read()
{
    level.sr_restart = 0;
    level.sr_restart_round = 0;
    t = strtok( getdvar( "sr_rs" ), " " );
    setdvar( "sr_rs", "" );

    if ( t.size == 3 && t[0] == level.sr_map && t[1] == "" + ( level.sr_attempt - 1 ) )
    {
        level.sr_restart = 1;
        level.sr_restart_round = int( t[2] );
    }
}

// the pause menu's Restart (_zm_gametype: menu response "restart_level_zm", then missionfailed)
sr_menu_restart_watch()
{
    self endon( "disconnect" );
    level endon( "end_game" );

    for (;;)
    {
        self waittill( "menuresponse", menu, response );

        if ( response == "restart_level_zm" )
            sr_restart_mark();
    }
}
