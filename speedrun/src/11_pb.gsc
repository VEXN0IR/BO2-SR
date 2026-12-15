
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
