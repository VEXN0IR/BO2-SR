
init()
{
    // the stock _clientids (every player gets a client id) - kept as it was
    level.clientid = 0;
    level thread sr_clientids();

    level.sr_version = "1.2";
    // filled in by PaP Loader 1.1+ (same length): see sr_integrity_read
    level.sr_integrity = "PAPV1:????????????????????????????????????????????????????????????????";
    if ( sessionmodeisonlinegame() )
        return;

    level.sr = sr_preset();
    level.sr_attempt = getdvarint( "sr_attempts" ) + 1;
    setdvar( "sr_attempts", level.sr_attempt );

    level.sr_flagged = 0;
    level.sr_reasons = "";
    level.sr_splits = 0;
    level.sr_done = 0;
    level.sr_mode = "VANILLA";
    level.sr_map = tolower( getdvar( "mapname" ) );
    sr_restart_read();
    level.sr_pap_done = 0;
    level.sr_split_names = [];
    level.sr_split_times = [];
    level.sr_split_text = "";
    level.sr_split_deltas = [];
    level.sr_split_dcolor = [];
    level.sr_pb_split = [];
    level.sr_pb_order = [];
    level.sr_split_seen = [];
    level.sr_side = "";
    level.sr_route = [];                        // 2.1: the Easter egg route's split labels (12_routes.gsc)
    level.sr_route_pos = -1;
    level.sr_wr = [];
    level.sr_wr_who = [];
    level.sr_wr_n = 0;
    level.sr_gold = [];
    level.sr_pb_label = "";
    level.sr_pb_text = "";
    level.sr_pb_color = ( 0.92, 0.92, 0.95 );
    sr_integrity_read();

    // online parity from the start, so everything that reads it at connect sees it (set again once every
    // init has run, in sr_mode_detect). 1.2 waited for the black screen while chasing the TranZit hang, which
    // turned out to be the menu's old file (maps/mp/_fxanim.gsc), not these flags.
    if ( level.sr.parity )
        sr_parity();

    // the HUD is up as soon as the first player is in (sr_hud_boot); the timer starts at the black screen
    level.sr_dvar_fp = sr_dvar_fingerprint( sr_watched_dvars() );
    sr_session_new();
    precacheshader( "white" );
    level thread sr_hud_boot();
    level thread sr_timer_start();
    level thread sr_mode_detect();
    level thread sr_tamper_watch();
    level thread sr_env_check();                // 2.2: remote memory tools (PaP Loader 1.4.2)
    level thread sr_splits_watch();
    level thread sr_main_quest_watch();
    level thread sr_freeze_at_game_end();
    level thread sr_onplayerconnect();
}

sr_clientids()
{
    for (;;)
    {
        level waittill( "connecting", player );
        player.clientid = level.clientid;
        level.clientid++;
    }
}

sr_parity()
{
    // what an online ranked game has: in init, and again once every init has run (sr_mode_detect)
    level.onlinegame = 1;
    level.rankedmatch = 1;
}

// SOLO-EE when the Solo-EE Offline patch runs on this map (it sets level.bo2sr_solo_ee in _zm_bot::init)
sr_mode_detect()
{
    flag_wait( "initial_blackscreen_passed" );

    if ( level.sr.parity )
        sr_parity();

    if ( isdefined( level.bo2sr_solo_ee ) )
        level.sr_mode = "SOLO-EE";

    // the Element 115 test menu (maps/mp/gametypes_zm/_scoreboard.gsc) is for testing only: a run with it loaded is flagged
    if ( isdefined( level.bo2sr_menu ) )
        sr_tamper( "ERR_MOD_MENU" );

    // the loader saw the Solo-EE file: it must be a released build, and it must be the one running
    if ( level.sr_ldr )
    {
        if ( isdefined( level.bo2sr_solo_ee ) && level.sr_solo_state != "V" )
            sr_tamper( "ERR_UNVERIFIED_GSC" );
        else if ( !isdefined( level.bo2sr_solo_ee ) && level.sr_solo_state != "-" )
            sr_tamper( "ERR_SOLO_NOT_RUNNING" );
    }

    sr_pb_query();                              // personal best for this map, start, player count and category
    sr_wr_query();                              // world records for this map, bank and player count (zwr.gg)
    sr_hud_refresh();
    sr_log( "START", "" );
}

sr_onplayerconnect()
{
    for (;;)
    {
        level waittill( "connected", player );
        player thread sr_onplayerspawned();
        player thread sr_restart_combo();
        player thread sr_menu_restart_watch();
        player thread sr_pap_watch();
    }
}

sr_onplayerspawned()
{
    self endon( "disconnect" );
    self waittill( "spawned_player" );          // the first spawn only

    // the Solo-EE helper player (Mob of the Dead's final flight): no profile, no perma-perks or bank - logged
    if ( sr_true( self.solo_helper ) || isdefined( self.pers["isBot"] ) && self.pers["isBot"] )
    {
        sr_log( "HELPER", "" );
        return;
    }

    if ( level.sr.perma )
        self thread sr_perma_perks();

    if ( level.sr.bank > 0 )
        self thread sr_bank();

    if ( level.sr.fridge )
        self thread sr_fridge();
}

sr_true( v )
{
    return isdefined( v ) && v;
}
