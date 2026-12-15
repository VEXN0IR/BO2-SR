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
