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
