// BO2-SR Speedrun & Anti-Cheat (patch_bo2_speedrun) - Black Ops II Zombies, Xbox 360 TU18. Created by V£XNØIR.
// maps/mp/gametypes_zm/_clientids.gsc - runs on every Zombies map from _globallogic::callback_startgametype.
// Works alone (VANILLA) or with the Solo-EE Offline patch (maps/mp/zombies/_zm_bot.gsc), which it detects
// (SOLO-EE). Offline and System Link only: on Xbox Live it only keeps the stock client ids.
// Only ZM Core scripts are called; map logic is read through level flags, notifies and fields.
// Integrity: PaP Loader 1.1+ hashes this file and the Solo-EE file on disk (SHA-256), checks them against the
// release list built into the loader, and writes the result into the PAPV1 line below before the game links it.
#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\gametypes_zm\_hud_util;

// @@PRESET-BEGIN  (written by build.py: standard)
sr_preset()
{
    cfg = spawnstruct();
    cfg.id = "standard";
    cfg.perma = 1;
    cfg.bank = 250;
    cfg.fridge = 1;
    cfg.parity = 1;
    cfg.label = "";
    return cfg;
}
// @@PRESET-END

init()
{
    // the stock _clientids (every player gets a client id) - kept as it was
    level.clientid = 0;
    level thread sr_clientids();

    level.sr_version = "2.2";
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
// ---------------------------------------------------------------- HUD (2.0): a LiveSplit-style panel, top right
// Made as soon as the map opens (the first player in), drawn above the intro's black screen:
//
//   +-----------------------------------+   top-right corner (fullscreen 640x480 units, x 472-636)
//   | Buried  Solo-EE               #12 |   map, category, attempt
//   | Power                -2.1  3:21.4 |   the last 4 splits: +/- against the PB run (green ahead, red behind,
//   | Pack-a-Punch         +0.4  5:02.9 |   gold = the best time ever at that split), the newest one in blue
//   | Maxis A                     6:58.0 |
//   |[Maxis B              -9.8  7:44.1]|
//   |                          12:34.5  |   the run timer, big: green running, gold done, red flagged
//   | Personal Best            12:41.0  |   from PaP Loader 1.3.0 (PaPLoader\pb); NEW PB / not approved at the end
//   | World Record              5:55.0  |   zwr.gg (PaPLoader\pb\wr.txt, PaP Loader 1.3.1); every 3 s the Xbox record
//   | Round 7                    0:42.3 |   the round number and this round's time
//   +-----------------------------------+
//   With a PB, the split rows also list the PB's next splits in grey with the PB's times, and the blue bar marks
//   the split you're on, as LiveSplit does.
//   bottom-left, the very corner:  <session ID> <attempt> <live frame> <check> <mode> <V|U|?><sha8> [FLAGGED ...]
//
// 23 server elements, all archived (the default): the menu's are not archived, so the two never share a pool.
// The run timer and the round timer count by themselves (settenthstimerup); the frame counter is a number
// (setvalue). 2.0: settenthstimerup( 0.05 ), never 0: the game's timer setter (TU18 0x8232D470) throws the
// script error "time %g should be > 0" for every timer kind but settimerup, which ended the calling thread -
// that was why 1.8's timer sat at 0:00.0 and 1.9's timers never showed (and the round number stopped at 1).
// The stock grief timer uses settenthstimerup( 0.1 ) for the same reason. Before the start (and after the end) the timer spot is a text element, swapped for a new timer
// element at the start and back for a text one at the end. Text only changes on an event (a split, a round, a
// flag, the end), so no string churn; every 0.5 s the same text is set again, which brings back anything
// another script's clearalltextafterhudelem removed. live frame = server frames since the map started (20 a
// second). check = 4 hex over the session, attempt, dvar fingerprint, mode and flag state.
sr_hud_boot()
{
    level waittill( "connected" );
    wait 0.05;
    sr_hud_init();
}

sr_hud_init()
{
    if ( isdefined( level.sr_live ) )
        return;

    L = 478;
    R = 630;
    level.sr_hud_l = L;
    level.sr_hud_r = R;
    level.sr_rows_y = [];

    for ( i = 0; i < 4; i++ )
        level.sr_rows_y[i] = 29 + i * 14;

    level.sr_bg = sr_hud_shader( L - 6, 10, ( R - L ) + 12, 148, ( 0, 0, 0 ), 0.45, 17 );
    level.sr_bar = sr_hud_shader( L - 3, 28, ( R - L ) + 6, 13, ( 0.16, 0.42, 0.95 ), 0, 18 );

    level.sr_title = sr_hud_text( "left", "top", L, 13, 1, ( 0.92, 0.92, 0.95 ) );
    level.sr_att = sr_hud_text( "right", "top", R, 13, 1, ( 0.62, 0.62, 0.68 ) );
    level.sr_row_name = [];
    level.sr_row_time = [];

    for ( i = 0; i < 4; i++ )
    {
        level.sr_row_name[i] = sr_hud_text( "left", "top", L, level.sr_rows_y[i], 1, ( 1, 1, 1 ) );
        level.sr_row_time[i] = sr_hud_text( "right", "top", R, level.sr_rows_y[i], 1, ( 1, 1, 1 ) );
    }

    sr_timer_show_text( "0:00.0" );             // until the players get control (sr_timer_start)
    level.sr_pbl = sr_hud_text( "left", "top", L, 116, 1, ( 0.62, 0.62, 0.68 ) );
    level.sr_pbv = sr_hud_text( "right", "top", R, 116, 1, ( 0.92, 0.92, 0.95 ) );
    level.sr_wrl = sr_hud_text( "left", "top", L, 130, 1, ( 0.62, 0.62, 0.68 ) );
    level.sr_wrv = sr_hud_text( "right", "top", R, 130, 1, ( 0.92, 0.92, 0.95 ) );
    level.sr_round_y = 144;
    level.sr_rlabel = sr_hud_text( "left", "top", L, level.sr_round_y, 1, ( 0.62, 0.62, 0.68 ) );
    level.sr_rnum = sr_hud_text( "left", "top", L + 33, level.sr_round_y, 1, ( 0.92, 0.92, 0.95 ) );

    // the verification line: bottom-left, the very corner
    level.sr_hx = 46;
    level.sr_row2 = 477;
    level.sr_pre = sr_hud_text( "right", "bottom", level.sr_hx, level.sr_row2, 1, ( 1, 1, 1 ) );
    level.sr_tick = sr_hud_text( "center", "bottom", level.sr_hx + 14, level.sr_row2, 1, ( 1, 1, 1 ) );
    level.sr_live = sr_hud_text( "left", "bottom", level.sr_hx + 28, level.sr_row2, 1, ( 1, 1, 1 ) );

    level.sr_rnum setvalue( 1 );
    level.sr_tick setvalue( sr_frame() );
    sr_hud_refresh();
    level thread sr_live_tick();
    level thread sr_round_watch();
}

sr_hud_base( x, y )
{
    e = newhudelem();
    e.horzalign = "fullscreen";
    e.vertalign = "fullscreen";
    e.x = x;
    e.y = y;
    e.alpha = 1;
    e.hidewheninmenu = 1;
    e.foreground = 1;
    return e;
}

sr_hud_text( alignx, aligny, x, y, scale, color )
{
    e = sr_hud_base( x, y );
    e.elemtype = "font";
    e.font = "objective";
    e.fontscale = scale;
    e.alignx = alignx;
    e.aligny = aligny;
    e.color = color;
    e.sort = 20;
    return e;
}

sr_hud_shader( x, y, w, h, color, alpha, sort )
{
    e = sr_hud_base( x, y );
    e.alignx = "left";
    e.aligny = "top";
    e.color = color;
    e.alpha = alpha;
    e.sort = sort;
    e setshader( "white", w, h );
    return e;
}

// every frame: the live frame number. Every 0.5 s: the text parts again (see the top).
sr_live_tick()
{
    n = 0;

    for (;;)
    {
        level.sr_tick setvalue( sr_frame() );
        n++;

        if ( n >= 10 )
        {
            n = 0;
            sr_hud_refresh();
        }

        wait 0.05;
    }
}

// the big timer's spot: a text element (before the start, after the end) or a running timer element
sr_timer_show_text( text )
{
    if ( isdefined( level.sr_timer ) )
        level.sr_timer destroy();

    level.sr_timer = sr_hud_text( "right", "top", level.sr_hud_r, 85, 2.3, sr_timer_color() );
    level.sr_timer settext( text );
}

sr_timer_show_running()
{
    if ( isdefined( level.sr_timer ) )
        level.sr_timer destroy();

    level.sr_timer = sr_hud_text( "right", "top", level.sr_hud_r, 85, 2.3, sr_timer_color() );
    t = 0.05;                                   // settenthstimerup refuses 0 (TU18 script error)

    if ( isdefined( level.sr_t0 ) && gettime() - level.sr_t0 > 50 )
        t = ( gettime() - level.sr_t0 ) / 1000; // Mob of the Dead: the run started in afterlife vision

    level.sr_timer settenthstimerup( t );
}

sr_timer_color()
{
    if ( level.sr_done )
        return ( 1, 0.82, 0.25 );

    if ( level.sr_flagged )
        return ( 1, 0.3, 0.3 );

    return ( 0.32, 1, 0.45 );
}

// this round's number. 2.2: no round timer - the PC Easter egg timer has none, and zwr.gg no longer allows
// in-game round timers in runs recorded after 2025-07-04 (news 86)
sr_round_watch()
{
    level endon( "end_game" );

    for (;;)
    {
        level waittill( "start_of_round" );

        if ( level.sr_done )
            continue;

        r = 1;

        if ( isdefined( level.round_number ) )
            r = level.round_number;

        level.sr_rnum setvalue( r );
    }
}

sr_round_freeze()
{
}

sr_hud_refresh()
{
    if ( !isdefined( level.sr_live ) )
        return;

    color = ( 1, 1, 1 );

    if ( level.sr_flagged )
        color = ( 1, 0.25, 0.25 );

    level.sr_pre.color = color;
    level.sr_tick.color = color;
    level.sr_live.color = color;
    level.sr_pre settext( sr_sid_text() + " " + sr_pad( level.sr_attempt, 2 ) );
    level.sr_live settext( sr_live_text() );

    level.sr_title settext( sr_map_name() + sr_side_tag() + "  " + sr_category() );
    level.sr_title.color = ( 0.92, 0.92, 0.95 );

    if ( level.sr_flagged )
        level.sr_title.color = ( 1, 0.25, 0.25 );   // 2.2: a flagged run shows red at the top too
    level.sr_att settext( "#" + level.sr_attempt );
    level.sr_rlabel settext( "Round" );
    level.sr_pbl settext( level.sr_pb_label );
    level.sr_pbv settext( level.sr_pb_text );
    level.sr_pbv.color = level.sr_pb_color;
    sr_wr_draw();
    sr_rows_draw();
    level.sr_timer.color = sr_timer_color();

    // only text elements get text again: the running timer element never gets settext
    if ( level.sr_done && isdefined( level.sr_final_text ) )
        level.sr_timer settext( level.sr_final_text );
    else if ( !isdefined( level.sr_t0 ) )
        level.sr_timer settext( "0:00.0" );
}

// the split rows: the splits done (time, +/- against the PB, colour) and, with a PB, the PB's next splits in grey
// with the PB's times. 4 rows: the last split done and the next 3, or the last 4 done. The blue bar marks the
// split you're on (the first one not done yet), or the newest one when none is left.
sr_rows_draw()
{
    names = [];
    times = [];
    colors = [];
    done = level.sr_split_names.size;

    for ( k = 0; k < done; k++ )
    {
        t = level.sr_split_times[k];
        c = ( 1, 1, 1 );

        if ( isdefined( level.sr_split_deltas[k] ) && level.sr_split_deltas[k] != "" )
        {
            t = level.sr_split_deltas[k] + "   " + t;
            c = level.sr_split_dcolor[k];
        }

        names[names.size] = level.sr_split_names[k];
        times[times.size] = t;
        colors[colors.size] = c;
    }

    if ( !level.sr_done && level.sr_route.size > 0 )
    {
        // 2.1: the route's next steps (12_routes.gsc), with the PB's time where the PB has that step
        for ( k = level.sr_route_pos + 1; k < level.sr_route.size; k++ )
        {
            lb = level.sr_route[k];

            if ( isdefined( level.sr_split_seen[lb] ) )
                continue;

            t = "";

            if ( isdefined( level.sr_pb_split[lb] ) )
                t = sr_fmt( level.sr_pb_split[lb] );

            names[names.size] = sr_name( lb );
            times[times.size] = t;
            colors[colors.size] = ( 0.55, 0.55, 0.6 );
        }
    }
    else if ( !level.sr_done )
    {
        for ( k = 0; k < level.sr_pb_order.size; k++ )
        {
            lb = level.sr_pb_order[k];

            if ( isdefined( level.sr_split_seen[lb] ) )
                continue;

            names[names.size] = sr_name( lb );
            times[times.size] = sr_fmt( level.sr_pb_split[lb] );
            colors[colors.size] = ( 0.55, 0.55, 0.6 );
        }
    }

    n = names.size;
    cur = done;                                 // the split you're on

    if ( cur >= n )
        cur = n - 1;

    first = cur - 1;

    if ( done == n )
        first = n - 4;

    if ( first > n - 4 )
        first = n - 4;

    if ( first < 0 )
        first = 0;

    for ( i = 0; i < 4; i++ )
    {
        k = first + i;

        if ( k < n )
        {
            level.sr_row_name[i] settext( names[k] );
            level.sr_row_time[i] settext( times[k] );
            level.sr_row_time[i].color = colors[k];
            level.sr_row_name[i].color = ( 1, 1, 1 );

            if ( k >= done )
                level.sr_row_name[i].color = ( 0.62, 0.62, 0.68 );
        }
        else
        {
            level.sr_row_name[i] settext( "" );
            level.sr_row_time[i] settext( "" );
        }
    }

    if ( n > 0 )
    {
        level.sr_bar.y = level.sr_rows_y[cur - first] - 1;
        level.sr_bar.alpha = 0.55;
    }
    else
        level.sr_bar.alpha = 0;
}

sr_map_name()
{
    loc = getdvar( "ui_zm_mapstartlocation" );

    switch ( level.script )
    {
        case "zm_transit":
            if ( loc == "town" )
                return "Town";

            if ( loc == "farm" )
                return "Farm";

            if ( getdvar( "g_gametype" ) == "zstandard" )
                return "Bus Depot";

            return "TranZit";
        case "zm_highrise":
            return "Die Rise";
        case "zm_buried":
            return "Buried";
        case "zm_prison":
            return "Mob of the Dead";
        case "zm_tomb":
            return "Origins";
        case "zm_nuked":
            return "Nuketown";
    }

    return level.script;
}

// 2.1: the side once the run shows it (12_routes.gsc), short so the title still fits: "Buried Maxis"
sr_side_tag()
{
    if ( level.sr_side == "rich" )
        return " Rich";

    if ( level.sr_side == "maxis" )
        return " Maxis";

    return "";
}

sr_category()
{
    c = "Vanilla";

    if ( level.sr_mode == "SOLO-EE" )
        c = "Solo-EE";

    if ( level.sr.label != "" )
        c = c + " " + level.sr.label;

    return c;
}

// split names as LiveSplit shows them: "POWER ON" -> "Power On", "PACK-A-PUNCH" -> "Pack-a-Punch", "KEY & DOGS" ->
// "Key & Dogs"; abbreviations (EE, EMP, PAP, ATD, PTS) and single letters (A, B, C) stay in capitals
sr_title( s )
{
    if ( s == "PACK-A-PUNCH" )
        return "Pack-a-Punch";

    keep = " EE EMP PAP ATD PTS ";
    words = strtok( s, " " );
    out = "";

    for ( i = 0; i < words.size; i++ )
    {
        w = words[i];

        if ( w.size > 1 && !issubstr( keep, " " + w + " " ) )
            w = getsubstr( w, 0, 1 ) + tolower( getsubstr( w, 1, w.size ) );

        if ( i )
            out = out + " ";

        out = out + w;
    }

    return out;
}

// the name in a split row: at most 14 characters
sr_name( label )
{
    nm = sr_title( label );

    if ( nm.size > 14 )
        nm = getsubstr( nm, 0, 14 );

    return nm;
}

sr_frame()
{
    return int( gettime() / 50 ) % 1000000;
}

sr_pad( n, width )
{
    s = "" + n;

    while ( s.size < width )
        s = "0" + s;

    return s;
}

sr_check()
{
    solo = 0;

    if ( level.sr_mode == "SOLO-EE" )
        solo = 1;

    c = ( level.sr_sid_hi * 31 + level.sr_sid_lo ) % 65521;
    c = ( c * 31 + level.sr_attempt ) % 65521;
    c = ( c * 31 + level.sr_dvar_fp ) % 65521;
    c = ( c * 31 + level.sr_flagged * 2 + solo ) % 65521;
    c = ( c * 31 + level.sr_nonce_hi ) % 65521;
    c = ( c * 31 + level.sr_nonce_lo ) % 65521;
    return c;
}

// the part after the live frame
sr_live_text()
{
    t = sr_hex4( sr_check() ) + " " + level.sr_mode;

    if ( level.sr.label != "" )
        t = t + " " + level.sr.label;

    t = t + " " + sr_check_char() + level.sr_self_sha;

    if ( level.sr_flagged )
        t = t + " FLAGGED " + level.sr_reasons;

    return t;
}

// what PaP Loader said about this file: V = its SHA-256 is on the loader's release list, U = it isn't,
// ? = no PaP Loader 1.1+ check (never counts as verified)
sr_check_char()
{
    if ( !level.sr_ldr )
        return "?";

    return level.sr_self;
}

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

// ---------------------------------------------------------------- session ID
// 8 hex digits from the match start time, two random numbers and the loader's per-map-load number (when PaP
// Loader 1.1+ filled it in). New every match start, restarts included: the first and last frame of a run's video
// must show the same ID, and the log has it.
sr_session_new()
{
    t = gettime();
    level.sr_sid_hi = ( randomint( 65536 ) + t + level.sr_nonce_hi ) % 65536;
    level.sr_sid_lo = ( randomint( 65536 ) + int( t / 65536 ) + level.sr_attempt * 7919 + level.sr_nonce_lo ) % 65536;
}

sr_sid_text()
{
    return sr_hex4( level.sr_sid_hi ) + sr_hex4( level.sr_sid_lo );
}

sr_hex4( v )
{
    digits = "0123456789ABCDEF";
    out = "";

    for ( i = 0; i < 4; i++ )
    {
        d = v % 16;
        out = getsubstr( digits, d, d + 1 ) + out;
        v = int( v / 16 );
    }

    return out;
}

// a flagged run gets a different ID from here on: a clean start spliced to a flagged end shows two IDs
sr_session_mutate()
{
    level.sr_sid_hi = ( level.sr_sid_hi * 31 + 42405 ) % 65536;
    level.sr_sid_lo = ( level.sr_sid_lo * 17 + 24301 ) % 65536;
}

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

// ---------------------------------------------------------------- PaP Loader's integrity line
// level.sr_integrity is "PAPV1:" + 64 characters. PaP Loader 1.1+ overwrites the 64 characters in this file's
// bytes (same length) before the game links it:
//   6 this file   V = SHA-256 on the loader's release list, U = not on it
//   8-15 this file's SHA-256 (first 8 hex)
//   17 Solo-EE file (scripts\maps\mp\zombies\_zm_bot.gsc): V / U / - (not there)
//   19-26 its SHA-256 (first 8 hex)
//   28-29 other scripts in PaP Loader's scripts folder (decimal, 99 = 99 or more)
//   31-38 the loader's number for this map load (hex)
//   40-44 loader version   46-69 the release name of this file
// Still "?" = an older loader, or none: the HUD says UNCHECKED, never VERIFIED.
sr_integrity_read()
{
    s = level.sr_integrity;
    level.sr_ldr = s.size == 70 && getsubstr( s, 6, 7 ) != "?";
    level.sr_self = "?";
    level.sr_self_sha = "????????";
    level.sr_solo_state = "?";
    level.sr_solo_sha = "????????";
    level.sr_extra = 0;
    level.sr_nonce_hi = 0;
    level.sr_nonce_lo = 0;
    level.sr_ldr_ver = "";
    level.sr_build = "";

    if ( !level.sr_ldr )
        return;

    level.sr_self = getsubstr( s, 6, 7 );
    level.sr_self_sha = getsubstr( s, 8, 16 );
    level.sr_solo_state = getsubstr( s, 17, 18 );
    level.sr_solo_sha = getsubstr( s, 19, 27 );
    level.sr_extra = sr_num( getsubstr( s, 28, 30 ), 10 );
    level.sr_nonce_hi = sr_num( getsubstr( s, 31, 35 ), 16 );
    level.sr_nonce_lo = sr_num( getsubstr( s, 35, 39 ), 16 );
    level.sr_ldr_ver = getsubstr( s, 40, 45 );
    level.sr_build = getsubstr( s, 46, 70 );
}

sr_num( text, base )
{
    digits = "0123456789ABCDEF";
    v = 0;

    for ( i = 0; i < text.size; i++ )
    {
        c = getsubstr( text, i, i + 1 );
        d = -1;

        for ( j = 0; j < base; j++ )
        {
            if ( getsubstr( digits, j, j + 1 ) == c )
            {
                d = j;
                break;
            }
        }

        if ( d < 0 )
            return 0;

        v = v * base + d;
    }

    return v;
}

// 2.2: the build, its verification and its hash in big letters at the start and the end of a run, so a video
// shows them (the PC timer flashes its script hashes at both points the same way). The line in the bottom-left
// corner stays the whole run.
sr_verify_flash()
{
    if ( !level.sr_ldr )
    {
        iprintlnbold( "BO2-SR " + level.sr_version + " - ^3UNCHECKED^7 (no PaP Loader check)" );
        return;
    }

    v = "^1NOT VERIFIED";

    if ( level.sr_self == "V" )
        v = "^2VERIFIED";

    t = sr_rtrim( level.sr_build ) + " " + v + "^7 " + level.sr_self_sha;

    if ( level.sr_solo_state != "-" && level.sr_solo_state != "?" )
    {
        s = "^1U";

        if ( level.sr_solo_state == "V" )
            s = "^2V";

        t = t + " ^7Solo-EE " + s + "^7 " + level.sr_solo_sha;
    }

    if ( level.sr_flagged )
        t = t + " ^1FLAGGED";

    iprintlnbold( t );
}

// the release name without the spaces that pad it in the PAPV1 slot
sr_rtrim( s )
{
    n = s.size;

    while ( n > 0 && getsubstr( s, n - 1, n ) == " " )
        n--;

    return getsubstr( s, 0, n );
}

// ---------------------------------------------------------------- attempt log records
// One line per event through logprint (the engine's game log): start, every split, restart, Easter egg, end of
// the game, every flag. Fields are ';'-separated:
//   BO2SR;1;<session>;<attempt>;<map>;<mode>;<event>;<detail>;<ms since start>;<gettime>;<CLEAN|FLAGGED>;<reasons>;
//   <this file SHA-256 (8)>;<Solo-EE state><its SHA-256 (8)>;<dvar fingerprint>;<live frame>
// PaP Loader keeps them in PaPLoader\logs\sr_attempt_logs.txt with a chained HMAC-SHA256 per line once it can
// read the game log; 1.2.0 signs each line as EVT;<line> through the game's logprint table entry.
sr_log( ev, detail )
{
    t = 0;

    if ( isdefined( level.sr_t0 ) )
        t = gettime() - level.sr_t0;

    state = "CLEAN";

    if ( level.sr_flagged )
        state = "FLAGGED";

    logprint( "BO2SR;1;" + sr_sid_text() + ";" + level.sr_attempt + ";" + level.sr_map + ";" + level.sr_mode + ";" + ev + ";" + detail + ";" + t + ";" + gettime() + ";" + state + ";" + level.sr_reasons + ";" + level.sr_self_sha + ";" + level.sr_solo_state + level.sr_solo_sha + ";" + sr_hex4( level.sr_dvar_fp ) + ";" + sr_frame() + "\n" );
}

// ---------------------------------------------------------------- personal bests (1.9, with PaP Loader 1.3.0+)
// The game can't write files; PaP Loader keeps the best times in PaPLoader\pb\ (one file per map, start and
// category, plus runs.txt with every finished run). Only an approved run counts: clean (no flag), the scripts
// verified, nothing else in scripts\. The question goes out through logprint; the loader answers in the dvar
// sr_pb before logprint returns, so it can be read on the next line:
//   sr_pb    = <key>|<PB ms>|<its session>|<1 if set since BO2 was started>|<SPLIT=ms,...>|<SPLIT=best ms,...>
//   sr_pbres = NEW|SLOWER|NOTAPPROVED|<previous PB ms>|<its session>|<1 if since BO2 was started>|<this run ms>
// key = <map>_<start>_<gametype>_<players>p_<VANILLA|SOLO-EE>[_<preset label>][_RICH|_MAXIS], e.g.
// zm_buried_processing_zclassic_1p_VANILLA_MAXIS (2.1: the side once it's known; asked again when it is).
// The session ID is new every attempt, so "the same session" here means set since BO2 was started this time
// (the same console boot); the PB's own session ID is shown either way.
// Without PaP Loader 1.3.0 both stay empty: no PB comparison, nothing else changes.
sr_pb_key()
{
    loc = getdvar( "ui_zm_mapstartlocation" );

    if ( loc == "" )
        loc = "x";

    k = level.sr_map + "_" + loc + "_" + getdvar( "g_gametype" ) + "_" + sr_humans() + "p_" + level.sr_mode;

    if ( level.sr.label != "" )
        k = k + "_" + level.sr.label;

    // 2.1: one PB per side on TranZit, Die Rise and Buried, once the side is known (12_routes.gsc)
    if ( level.sr_side == "rich" )
        k = k + "_RICH";
    else if ( level.sr_side == "maxis" )
        k = k + "_MAXIS";

    return sr_key_clean( k );
}

// players in the run (not the Solo-EE helper or any test client)
sr_humans()
{
    n = 0;
    players = getplayers();

    for ( i = 0; i < players.size; i++ )
    {
        if ( sr_true( players[i].solo_helper ) || isdefined( players[i].pers["isBot"] ) && players[i].pers["isBot"] )
            continue;

        n++;
    }

    return n;
}

// a file name: letters, digits, '_' and '-' only, at most 60
sr_key_clean( k )
{
    ok = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-";
    out = "";

    for ( i = 0; i < k.size && i < 60; i++ )
    {
        c = getsubstr( k, i, i + 1 );

        if ( !issubstr( ok, c ) )
            c = "_";

        out = out + c;
    }

    return out;
}

sr_pb_query()
{
    level.sr_pb_key = sr_pb_key();
    level.sr_pb_total = 0;
    level.sr_pb_sid = "";
    level.sr_pb_same = 0;
    level.sr_pb_split = [];
    level.sr_pb_order = [];
    level.sr_gold = [];
    setdvar( "sr_pb", "" );
    setdvar( "sr_pbres", "" );
    sr_log( "PBQ", level.sr_pb_key );
    t = strtok( getdvar( "sr_pb" ), "|" );

    if ( t.size < 6 || t[0] != level.sr_pb_key )
        return;                                 // no PaP Loader 1.3.0: the PB row stays empty


    level.sr_pb_total = int( t[1] );
    level.sr_pb_sid = t[2];
    level.sr_pb_same = int( t[3] );
    level.sr_pb_split = sr_pb_list( t[4] );
    level.sr_pb_order = sr_pb_order( t[4] );
    level.sr_gold = sr_pb_list( t[5] );

    level.sr_pb_label = "Personal Best";
    level.sr_pb_text = "none yet";

    if ( level.sr_pb_total > 0 )
        level.sr_pb_text = sr_fmt( level.sr_pb_total );
}

sr_pb_list( s )
{
    out = [];

    if ( s == "-" )
        return out;

    items = strtok( s, "," );

    for ( i = 0; i < items.size; i++ )
    {
        kv = strtok( items[i], "=" );

        if ( kv.size == 2 )
            out[kv[0]] = int( kv[1] );
    }

    return out;
}

// the PB run's split labels in the order they came (the loader keeps that order)
sr_pb_order( s )
{
    out = [];

    if ( s == "-" )
        return out;

    items = strtok( s, "," );

    for ( i = 0; i < items.size; i++ )
    {
        kv = strtok( items[i], "=" );

        if ( kv.size == 2 )
            out[out.size] = kv[0];
    }

    return out;
}

// ---------------------------------------------------------------- world records (2.0, with PaP Loader 1.3.1+)
// zwr.gg's BO2 Easter egg speedrun boards, kept in PaPLoader\pb\wr.txt (Olympus 360 installs and updates it from
// the database as "BO2-SR World Records"; a GitHub job there re-reads zwr.gg every day). The script asks with
// "WRQ <map>/<bank|nobank>/<players>"; PaP Loader answers in sr_wr before logprint returns:
//   sr_wr = <side>/<platform>=<ms>/<holders>,...   side rich|maxis|- (no sides), platform all|xbox|ps|pc
// bank: zwr.gg has With Bank and No Bank boards; the standard preset fills the bank, so it's compared with
// With Bank, the timer preset with No Bank. Without the file or PaP Loader 1.3.1 the World Record row is empty.
sr_wr_query()
{
    level.sr_wr = [];
    level.sr_wr_who = [];
    setdvar( "sr_wr", "" );
    bank = "nobank";

    if ( level.sr.bank > 0 )
        bank = "bank";

    sr_log( "WRQ", level.sr_map + "/" + bank + "/" + sr_humans() );
    items = strtok( getdvar( "sr_wr" ), "," );

    for ( i = 0; i < items.size; i++ )
    {
        kv = strtok( items[i], "=" );

        if ( kv.size != 2 )
            continue;

        v = strtok( kv[1], "/" );

        if ( v.size < 1 )
            continue;

        level.sr_wr[kv[0]] = int( v[0] );
        level.sr_wr_who[kv[0]] = "";

        if ( v.size > 1 )
            level.sr_wr_who[kv[0]] = v[1];
    }
}

// the record time(s) for one platform: this side's once it's known (2.1: every side map, 12_routes.gsc), both
// sides' before that, "" for none
sr_wr_text( plat )
{
    if ( isdefined( level.sr_wr["-/" + plat] ) )
        return sr_fmt( level.sr_wr["-/" + plat] );

    if ( level.sr_side != "" )
    {
        if ( isdefined( level.sr_wr[level.sr_side + "/" + plat] ) )
            return sr_fmt( level.sr_wr[level.sr_side + "/" + plat] );

        return "";
    }

    out = "";

    if ( isdefined( level.sr_wr["rich/" + plat] ) )
        out = "R " + sr_fmt( level.sr_wr["rich/" + plat] );

    if ( isdefined( level.sr_wr["maxis/" + plat] ) )
    {
        if ( out != "" )
            out = out + "  ";

        out = out + "M " + sr_fmt( level.sr_wr["maxis/" + plat] );
    }

    return out;
}

// the World Record row: the record for all platforms, every 3 s the Xbox record when there is one
sr_wr_draw()
{
    level.sr_wr_n++;
    label = "World Record";
    text = sr_wr_text( "all" );
    xb = sr_wr_text( "xbox" );

    if ( xb != "" && ( int( level.sr_wr_n / 6 ) % 2 == 1 || text == "" ) )
    {
        label = "Xbox Record";
        text = xb;
    }

    if ( text == "" )
        label = "";

    if ( isdefined( level.sr_wr_beaten ) )
        level.sr_wrv.color = ( 1, 0.82, 0.25 );

    level.sr_wrl settext( label );
    level.sr_wrv settext( text );
}

// after the Easter egg: this run against the record(s) for the side it finished on
sr_wr_result( label )
{
    side = "-";

    if ( issubstr( label, "MAXIS" ) )
        side = "maxis";
    else if ( issubstr( label, "RICHTOFEN" ) )
        side = "rich";

    if ( side != "-" )
        level.sr_side = side;

    plats = [];
    plats[0] = "all";
    plats[1] = "xbox";
    note = "";

    if ( level.sr_flagged )
        note = " (this run isn't approved)";

    for ( i = 0; i < plats.size; i++ )
    {
        key = side + "/" + plats[i];

        if ( !isdefined( level.sr_wr[key] ) )
            continue;

        wr = level.sr_wr[key];
        name = "World record";

        if ( plats[i] == "xbox" )
            name = "Xbox record";

        if ( level.sr_final_ms < wr )
        {
            level.sr_wr_beaten = 1;
            iprintln( "^3Faster than the " + name + " " + sr_fmt( wr ) + " (" + level.sr_wr_who[key] + ")^7" + note + " - zwr.gg needs the video to count it" );
        }
        else
            iprintln( name + " " + sr_fmt( wr ) + " (" + level.sr_wr_who[key] + "): " + sr_fmt_delta( level.sr_final_ms - wr ) );
    }

    sr_hud_refresh();
}

// the split column: +/- against the PB run's time at this split; gold = the best time ever at this split
sr_pb_split( label, ms, n )
{
    level.sr_split_deltas[n] = "";
    level.sr_split_dcolor[n] = ( 1, 1, 1 );

    if ( !isdefined( level.sr_pb_split[label] ) )
        return;

    d = ms - level.sr_pb_split[label];
    level.sr_split_deltas[n] = sr_fmt_delta( d );
    level.sr_split_dcolor[n] = ( 1, 0.35, 0.35 );

    if ( d <= 0 )
        level.sr_split_dcolor[n] = ( 0.32, 1, 0.45 );

    if ( isdefined( level.sr_gold[label] ) && ms < level.sr_gold[label] )
        level.sr_split_dcolor[n] = ( 1, 0.82, 0.25 );

    level.sr_behind = d > 0;
}

sr_fmt_delta( d )
{
    sign = "+";

    if ( d < 0 )
    {
        sign = "-";
        d = 0 - d;
    }

    if ( d >= 60000 )
        return sign + sr_fmt( d );

    return sign + int( d / 1000 ) + "." + int( ( d % 1000 ) / 100 );
}

// after the Easter egg's EE line: what PaP Loader made of this run
sr_pb_result()
{
    t = strtok( getdvar( "sr_pbres" ), "|" );

    if ( t.size < 5 )
        return;

    prev = int( t[1] );
    ms = int( t[4] );
    when = "an earlier BO2 session";

    if ( t[3] == "1" )
        when = "since BO2 started";

    level.sr_pb_label = "Personal Best";

    if ( t[0] == "NEW" )
    {
        level.sr_pb_text = "NEW PB! " + sr_fmt( ms );
        level.sr_pb_color = ( 1, 0.82, 0.25 );

        if ( prev > 0 )
            iprintlnbold( "NEW PB " + sr_fmt( ms ) + " - beat " + sr_fmt( prev ) + " (session " + t[2] + ", " + when + ")" );
        else
            iprintlnbold( "FIRST PB " + sr_fmt( ms ) + " - saved in PaPLoader\\pb" );
    }
    else if ( t[0] == "SLOWER" )
    {
        level.sr_pb_text = sr_fmt( prev ) + "  (" + sr_fmt_delta( ms - prev ) + ")";
        level.sr_pb_color = ( 1, 0.35, 0.35 );
        iprintlnbold( "Approved: " + sr_fmt( ms ) + " - PB " + sr_fmt( prev ) + " (session " + t[2] + ", " + when + ")" );
    }
    else
    {
        level.sr_pb_label = "Not approved";
        level.sr_pb_text = "not saved";
        level.sr_pb_color = ( 1, 0.35, 0.35 );
        iprintlnbold( "Not approved (" + level.sr_reasons + ") - not saved as a PB" );
    }

    sr_hud_refresh();
}
// ---------------------------------------------------------------- Easter egg routes (speedrun 2.1)
// The splits for each map and side, named after the runner's own route sheet (V£XNØIR, 2026-12-14). Every step
// is a signal the map's own scripts give (a flag, a notify or a value they set); nothing is guessed from where
// a player stands. Labels are at most 14 characters (the HUD column) and never contain ; | , =.
// Side maps (TranZit, Die Rise, Buried): the side is set by the first step only that side does, or at once when
// the profiles' last finished side leaves only one (the game blocks the side finished last time). Until then
// only the steps both sides share are listed. A later step of the other side wins (an accidental power-off on
// TranZit doesn't lock a Richtofen run to Maxis). With the side known, the personal best and the world record
// rows switch to that side's.
// Not a split: Die Rise Maxis "Mahjong tile decoded" (reading the tiles has no game signal).
// 2.2: the last split of each route is where the PC Easter egg timer ZWR links (T6EE 6.4) stops (04_timer.gsc
// sr_main_quest_watch): Die Rise both sides at "High Maintenance" (the fireball hits a player after the spire),
// Mob of the Dead solo at the headsets / co-op 2 s after the showdown, Buried at sq_*_complete, Origins when the
// game ends after Samantha is freed.
sr_route_for( side )
{
    if ( getdvar( "g_gametype" ) != "zclassic" )
        return [];

    s = "";

    switch ( level.script )
    {
        case "zm_transit":
            s = "POWER ON,EMP GRENADES";

            if ( side == "rich" )
                s = "POWER ON,JET GUN,25 EXPLOSIVES,EMP GRENADES,4 LAMP POSTS";
            else if ( side == "maxis" )
                s = "POWER ON,POWER OFF,EMP GRENADES,AVOGADRO,EMP AVOGADRO,LAMPS";

            break;
        case "zm_highrise":
            s = "POWER ON,TRAMPLE STEAM,NAV TABLE,ELEVATORS,FLOOR SYMBOLS,DRAGON ORBS";

            if ( side == "rich" )
                s = "POWER ON,TRAMPLE STEAM,NAV TABLE,SLIQUIFIER,ELEVATORS,FLOOR SYMBOLS,DRAGON ORBS,SLIQUIFY ORBS,SACRIFICE,SPIRE";
            else if ( side == "maxis" )
                s = "TRAMPLE STEAM,POWER ON,NAV TABLE,ELEVATORS,FLOOR SYMBOLS,DRAGON ORBS,BUDDHA KILLS,PAP KNIFE,4 TRAMPLES,2 ORBS,GALVAKNUCKLES,SPIRE";

            break;
        case "zm_buried":
            s = "FREE ARTHUR,POWER ON";

            if ( side == "rich" )
                s = "FREE ARTHUR,POWER ON,GUILLOTINE,FREEZE ORBS,LANTERN,CIPHER SIGNS,WISP + SOULS,ROUND INFINITY,MAZE LEVERS,SHARPSHOOTER";
            else if ( side == "maxis" )
                s = "FREE ARTHUR,POWER ON,GALLOWS,BREAK ORBS,LANTERN,CIPHER SIGNS,WISP ESCORT,MAZE BELLS,SHARPSHOOTERS";

            break;
        case "zm_prison":                       // solo ends at the headsets, as on the PC timer
            s = "KEY & DOGS,PLANE BUILT,FLIGHT 1,SPOON & SKULLS,FLIGHT 2,FLIGHT 3,SPIRAL NUMBERS,AUDIO HEADSETS";

            if ( sr_humans() > 1 )
                s = s + ",FINAL FLIGHT,SHOWDOWN";

            break;
        case "zm_tomb":
            s = "6 GENERATORS,GRAMOPHONE,BUILD STAFFS,UPGRADE STAFFS,4 SOUL CHESTS,G-STRIKES,ASCEND,RAIN FIRE,UNLEASH HORDE,WINGED BEAST,RAISE HELL,FREEDOM";
            break;
    }

    if ( s == "" )
        return [];

    return strtok( s, "," );
}

// the furthest route step done so far (the HUD lists the steps after it)
sr_route_pos_calc()
{
    level.sr_route_pos = -1;

    for ( k = 0; k < level.sr_route.size; k++ )
    {
        if ( isdefined( level.sr_split_seen[level.sr_route[k]] ) )
            level.sr_route_pos = k;
    }
}

sr_route_mark( label )
{
    for ( k = level.sr_route_pos + 1; k < level.sr_route.size; k++ )
    {
        if ( level.sr_route[k] == label )
        {
            level.sr_route_pos = k;
            return;
        }
    }
}

// side: "rich" or "maxis". Logged, and the PB is asked for again with the side in its key (PaP Loader 1.4.1
// keeps the splits already sent in this session).
sr_side_set( side )
{
    if ( side == "" || level.sr_side == side || level.sr_done )
        return;

    level.sr_side = side;

    if ( level.sr_route.size > 0 )
    {
        level.sr_route = sr_route_for( side );
        sr_route_pos_calc();
    }

    sr_log( "SIDE", side );

    if ( isdefined( level.sr_pb_key ) )
        sr_pb_query();

    sr_hud_refresh();
}

// the game only offers the side the players didn't finish last time (TranZit, Die Rise, Buried)
sr_side_from_stats()
{
    level endon( "end_game" );
    wait 3;
    r = sr_true( level.richcompleted );
    m = sr_true( level.maxcompleted );

    if ( r && !m )
        sr_side_set( "maxis" );
    else if ( m && !r )
        sr_side_set( "rich" );
}

// one route step: only on its side (side "" = both), once
sr_step( label, side )
{
    if ( side != "" && level.sr_side != "" && level.sr_side != side )
        return;

    if ( isdefined( level.sr_split_seen[label] ) )
        return;

    sr_split( label );
}

sr_step_do( label, side, defines )
{
    if ( defines )
        sr_side_set( side );

    sr_step( label, side );
}

sr_step_flag( f, label, side, defines )
{
    level endon( "end_game" );

    if ( !flag_exists( f ) )
        return;

    flag_wait( f );
    sr_step_do( label, side, defines );
}

sr_step_notify( n, label, side, defines )
{
    level endon( "end_game" );
    level waittill( n );
    sr_step_do( label, side, defines );
}

// a step both sides do under different names
sr_side_label( rich_label, maxis_label )
{
    if ( level.sr_side == "maxis" )
        return maxis_label;

    return rich_label;
}

sr_step_notify2( n, rich_label, maxis_label )
{
    level endon( "end_game" );
    level waittill( n );
    sr_step( sr_side_label( rich_label, maxis_label ), "" );
}

sr_step_flag2( f, rich_label, maxis_label )
{
    level endon( "end_game" );

    if ( !flag_exists( f ) )
        return;

    flag_wait( f );
    sr_step( sr_side_label( rich_label, maxis_label ), "" );
}

sr_side_notify( n, side )
{
    level endon( "end_game" );
    level waittill( n );
    sr_side_set( side );
}

// a buildable finished at a work bench (_zm_buildables sets level.buildables_built[name])
sr_step_built( name, label, side )
{
    level endon( "end_game" );

    while ( !level.sr_done )
    {
        wait 0.25;

        if ( isdefined( level.buildables_built ) && sr_true( level.buildables_built[name] ) )
        {
            sr_step( label, side );
            return;
        }
    }
}

// the first player holding a weapon (EMP grenades, G-strikes)
sr_step_weapon( w, label )
{
    level endon( "end_game" );

    while ( !level.sr_done )
    {
        wait 0.25;

        if ( sr_anyone_has( w ) )
        {
            sr_step( label, "" );
            return;
        }
    }
}

sr_anyone_has( w )
{
    players = getplayers();

    for ( i = 0; i < players.size; i++ )
    {
        if ( sr_true( players[i].solo_helper ) )
            continue;

        if ( players[i] hasweapon( w ) )
            return 1;
    }

    return 0;
}

sr_sq( side, key )
{
    return isdefined( level.sq_progress ) && isdefined( level.sq_progress[side] ) && sr_true( level.sq_progress[side][key] );
}

sr_routes_start()
{
    switch ( level.script )
    {
        case "zm_transit":
            level thread sr_side_from_stats();
            level thread sr_route_transit();
            break;
        case "zm_highrise":
            level thread sr_side_from_stats();
            level thread sr_route_highrise();
            break;
        case "zm_buried":
            level thread sr_side_from_stats();
            level thread sr_route_buried();
            break;
        case "zm_prison":
            level thread sr_route_prison();
            break;
        case "zm_tomb":
            level thread sr_route_tomb();
            break;
    }
}

// ---- TranZit (zm_transit_sq.gsc: level.sq_progress, the power_on flag; _zm_ai_avogadro.gsc: level.avogadro)
// Richtofen: A = Jet Gun overheated at the pylon, B = 25 explosive kills there, C = 4 lamp posts EMP'd.
// Maxis: power back off, B = the Avogadro EMP'd at the pylon, C = the lamps. The end (FINISHED) stops the timer.
sr_route_transit()
{
    level endon( "end_game" );
    was_on = 0;
    cloud = 0;

    while ( !level.sr_done )
    {
        wait 0.1;

        if ( flag( "power_on" ) )
        {
            was_on = 1;
            sr_step( "POWER ON", "" );
        }
        else if ( was_on && !isdefined( level.sr_split_seen["POWER OFF"] ) )
        {
            if ( level.sr_side == "" )          // the power back off: Maxis's side (not after a Richtofen step)
                sr_side_set( "maxis" );

            sr_step( "POWER OFF", "maxis" );
        }

        if ( !isdefined( level.sr_split_seen["EMP GRENADES"] ) && sr_anyone_has( "emp_grenade_zm" ) )
            sr_step( "EMP GRENADES", "" );

        if ( sr_sq( "rich", "A_complete" ) )
            sr_step_do( "JET GUN", "rich", 1 );

        if ( sr_sq( "rich", "B_complete" ) )
            sr_step( "25 EXPLOSIVES", "rich" );

        if ( sr_sq( "maxis", "B_complete" ) )
            sr_step_do( "EMP AVOGADRO", "maxis", 1 );

        // the Avogadro back down from its cloud (cloud_update clears _in_cloud when it returns)
        if ( isdefined( level.avogadro ) && isdefined( level.avogadro.state ) )
        {
            st = level.avogadro.state;
            back = 0;

            if ( st == "cloud" )
            {
                if ( sr_true( level.avogadro._in_cloud ) )
                    cloud = 1;
                else if ( cloud && isdefined( level.avogadro._in_cloud ) )
                    back = 1;
            }
            else if ( cloud && st != "exiting" && st != "chamber" )
                back = 1;

            if ( back )
            {
                cloud = 0;

                if ( level.sr_side == "maxis" )
                    sr_step( "AVOGADRO", "maxis" );
            }
        }
    }
}

// ---- Die Rise (zm_highrise_sq*.gsc). Common: atd (elevators, floor symbols), slb (dragon orbs sniped).
// Richtofen sq_1: ssp_1 (orbs sliquified), pts_1 (trample sacrifice -> sq_ric_tower_complete).
// Maxis sq_2: ssp_2 (Buddha room corpses, PaP ballistic knife), pts_2 (pads on the 4 lion spots, 2 orbs into
// the generators). Both: the tower legs punched with Galvaknuckles; the fireball that hits a player ends it.
sr_route_highrise()
{
    level thread sr_step_flag( "power_on", "POWER ON", "", 0 );
    level thread sr_step_built( "springpad_zm", "TRAMPLE STEAM", "" );
    level thread sr_step_flag( "sq_nav_built", "NAV TABLE", "", 0 );
    level thread sr_step_built( "slipgun_zm", "SLIQUIFIER", "rich" );
    level thread sr_step_flag( "sq_atd_elevator_activated", "ELEVATORS", "", 0 );
    level thread sr_step_flag( "sq_atd_drg_puzzle_complete", "FLOOR SYMBOLS", "", 0 );
    level thread sr_step_notify( "sq_slb_completed", "DRAGON ORBS", "", 0 );
    level thread sr_side_notify( "ssp1_ball_first_sliquified", "rich" );
    level thread sr_step_notify( "sq_1_ssp_1_completed", "SLIQUIFY ORBS", "rich", 1 );
    level thread sr_step_flag( "sq_ric_tower_complete", "SACRIFICE", "rich", 1 );
    level thread sr_step_flag( "ssp2_corpses_in_place", "BUDDHA KILLS", "maxis", 1 );
    level thread sr_step_flag( "ssp2_resurrection_done", "PAP KNIFE", "maxis", 1 );
    level thread sr_step_lion_pads();
    level thread sr_step_notify( "sq_2_pts_2_completed", "2 ORBS", "maxis", 1 );
    level thread sr_step_galva();
}

// pts_2: a pad has stood on each of the 4 lion spots (s.springpad; Solo-EE's stand-ins count the same)
sr_step_lion_pads()
{
    level endon( "end_game" );
    had = [];

    while ( !level.sr_done )
    {
        wait 0.25;

        if ( level.sr_side == "rich" )
            continue;

        spots = getstructarray( "pts_lion", "targetname" );

        if ( !isdefined( spots ) || spots.size == 0 )
            continue;

        n = 0;

        for ( i = 0; i < spots.size; i++ )
        {
            if ( isdefined( spots[i].springpad ) )
                had[i] = 1;

            if ( isdefined( had[i] ) )
                n++;
        }

        if ( n >= spots.size )
        {
            sr_step( "4 TRAMPLES", "maxis" );
            return;
        }
    }
}

sr_step_galva()
{
    level endon( "end_game" );

    while ( !level.sr_done )
    {
        wait 0.25;
        players = getplayers();

        for ( i = 0; i < players.size; i++ )
        {
            m = players[i].current_melee_weapon;

            if ( isdefined( m ) && ( m == "tazer_knuckles_zm" || m == "tazer_knuckles_upgraded_zm" ) || players[i] hasweapon( "tazer_knuckles_zm" ) )
            {
                sr_step( "GALVAKNUCKLES", "maxis" );
                return;
            }
        }
    }
}

// ---- Buried (zm_buried_sq*.gsc): bt = the tower built (sq_is_ric_tower_built: guillotine, sq_is_max_tower_built:
// gallows), mta = the 4 orbs, ftl = the lantern charged, ts = the cipher sign shot, ctw = the wisp (sq_wisp_success),
// tpo = Richtofen's round infinity, ip = the maze (levers / bells), ows = the sharpshooter (buried_sidequest_achieved,
// the end). Arthur: _zm_ai_sloth.gsc level.sloth leaving its jail states.
sr_route_buried()
{
    level thread sr_step_arthur();
    level thread sr_step_flag( "power_on", "POWER ON", "", 0 );
    level thread sr_step_flag( "sq_is_ric_tower_built", "GUILLOTINE", "rich", 1 );
    level thread sr_step_flag( "sq_is_max_tower_built", "GALLOWS", "maxis", 1 );
    level thread sr_step_notify2( "sq_mta_completed", "FREEZE ORBS", "BREAK ORBS" );
    level thread sr_step_flag( "ftl_lantern_charged", "LANTERN", "", 0 );
    level thread sr_step_notify( "sq_ts_completed", "CIPHER SIGNS", "", 0 );
    level thread sr_step_flag2( "sq_wisp_success", "WISP + SOULS", "WISP ESCORT" );
    level thread sr_step_notify( "sq_tpo_completed", "ROUND INFINITY", "rich", 0 );
    level thread sr_step_notify2( "sq_ip_completed", "MAZE LEVERS", "MAZE BELLS" );
}

sr_step_arthur()
{
    level endon( "end_game" );
    jailed = 0;

    while ( !level.sr_done )
    {
        wait 0.25;

        if ( !isdefined( level.sloth ) || !isdefined( level.sloth.state ) )
            continue;

        if ( issubstr( level.sloth.state, "jail" ) )
            jailed = 1;
        else if ( jailed )
        {
            sr_step( "FREE ARTHUR", "" );
            return;
        }
    }
}

// ---- Mob of the Dead (zm_alcatraz_sq.gsc, zm_prison_spoon.gsc, zm_prison_sq_bg.gsc, zm_prison_sq_final.gsc)
// The key and the 3 dogs fed, the plane built, each flight (plane_departed; level.n_quest_iteration_count is the
// trip number, quest_completed_thrice = the final flight), the spoon and the 5 skulls, the 4 nixie codes, the
// audio headsets (level.m_headphones made, then deleted after the last log), the showdown (the end).
sr_route_prison()
{
    level thread sr_step_key_dogs();
    level thread sr_step_flag( "plane_built", "PLANE BUILT", "", 0 );
    level thread sr_step_flights();
    level thread sr_step_spoon();
    level thread sr_step_nixie_final();
    level thread sr_step_headsets();
}

sr_step_key_dogs()
{
    level endon( "end_game" );

    if ( !flag_exists( "key_found" ) || !flag_exists( "soul_catchers_charged" ) )
        return;

    flag_wait( "key_found" );
    flag_wait( "soul_catchers_charged" );
    sr_step( "KEY & DOGS", "" );
}

sr_step_flights()
{
    level endon( "end_game" );

    if ( !flag_exists( "plane_departed" ) )
        return;

    while ( !level.sr_done )
    {
        flag_wait( "plane_departed" );

        if ( flag( "quest_completed_thrice" ) )
            sr_step( "FINAL FLIGHT", "" );
        else if ( isdefined( level.n_quest_iteration_count ) && level.n_quest_iteration_count >= 1 && level.n_quest_iteration_count <= 3 )
            sr_step( "FLIGHT " + level.n_quest_iteration_count, "" );

        flag_waitopen( "plane_departed" );
    }
}

sr_step_spoon()
{
    level endon( "end_game" );

    if ( !flag_exists( "spoon_obtained" ) )
        return;

    level waittill( "all_macguffins_acquired" );
    flag_wait( "spoon_obtained" );
    sr_step( "SPOON & SKULLS", "" );
}

sr_step_nixie_final()
{
    level endon( "end_game" );
    level waittill_multiple( "nixie_final_386", "nixie_final_481", "nixie_final_101", "nixie_final_872" );
    sr_step( "SPIRAL NUMBERS", "" );
}

// co-op only (solo, the headsets end the run: sr_prison_end): the PC timer's rule - 10 s after the 4 codes, when
// the last headset is gone
sr_step_headsets()
{
    level endon( "end_game" );

    if ( sr_humans() <= 1 )
        return;

    level waittill_multiple( "nixie_final_386", "nixie_final_481", "nixie_final_101", "nixie_final_872" );
    wait 10;

    while ( isdefined( level.m_headphones ) )
        wait 0.05;

    sr_step( "AUDIO HEADSETS", "" );
}

// ---- Origins (zm_tomb_capture_zones.gsc, zm_tomb_craftables.gsc, zm_tomb_challenges.gsc, zm_tomb_ee_main*.gsc)
// The 6 generators (all_zones_captured), the gramophone picked up, the staffs built / upgraded, the 4 soul chests
// (level.n_soul_boxes_completed), G-strikes (beacon_zm) in hand, then the main quest steps: Ascend from Darkness
// (staffs placed), Rain Fire, Unleash the Horde, Skewer the Winged Beast, Raise Hell, Freedom (the end).
sr_route_tomb()
{
    level thread sr_step_flag( "all_zones_captured", "6 GENERATORS", "", 0 );
    level thread sr_step_notify( "gramophone_vinyl_player_picked_up", "GRAMOPHONE", "", 0 );
    level thread sr_step_flag( "ee_all_staffs_crafted", "BUILD STAFFS", "", 0 );
    level thread sr_step_flag( "ee_all_staffs_upgraded", "UPGRADE STAFFS", "", 0 );
    level thread sr_step_soul_chests();
    level thread sr_step_weapon( "beacon_zm", "G-STRIKES" );
    level thread sr_step_flag( "ee_all_staffs_placed", "ASCEND", "", 0 );
    level thread sr_step_flag( "ee_mech_zombie_hole_opened", "RAIN FIRE", "", 0 );
    level thread sr_step_flag( "ee_mech_zombie_fight_completed", "UNLEASH HORDE", "", 0 );
    level thread sr_step_flag( "ee_maxis_drone_retrieved", "WINGED BEAST", "", 0 );
    level thread sr_step_flag( "ee_souls_absorbed", "RAISE HELL", "", 0 );
}

sr_step_soul_chests()
{
    level endon( "end_game" );

    while ( !level.sr_done )
    {
        wait 0.25;

        if ( isdefined( level.n_soul_boxes_completed ) && level.n_soul_boxes_completed >= 4 )
        {
            sr_step( "4 SOUL CHESTS", "" );
            return;
        }
    }
}
