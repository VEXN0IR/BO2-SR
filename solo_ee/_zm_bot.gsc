// BO2 Solo-EE Offline (patch_solo_ee) v1.4 - Black Ops II Zombies, Xbox 360 TU18. Created by V£XNØIR.
// maps/mp/zombies/_zm_bot.gsc: the stock file is an empty stub (a development-build print only) that _zm.gsc
// calls on every Zombies map, so this patch never shares a file with the speedrun patch (_clientids.gsc).
//
// 1.4: the fewer-player changes are now exactly those of the PC Easter egg timer ZWR links (HuthTV's T6EE 6.4
// "madeup" mode, after Hadi77KSA's any-player scripts) - no more, no less - so console and PC runs compare:
//  - Navcards (TranZit, Die Rise, Buried, any player count): each player's "table built" and "navcard applied"
//    stats for the map are put in at the start, as on PC (the nav table spawns built, no card to swipe).
//  - TranZit Maxis, alone: one turbine counts for the two at the tower and at the lamp (2+ players: vanilla).
//    TranZit Richtofen: vanilla.
//  - Die Rise elevators: as many elevators held at once as there are players (1.3: every player on any one).
//  - Die Rise floor symbols: as many symbols lit in order as there are players; the rest switch off lit.
//  - Die Rise Richtofen trample steams: as many pads placed as there are players.
//  - Die Rise Maxis trample steams (lion spots): with fewer than 4 a ball may go on a pair already flinging one;
//    alone, one pad takes a ball (no pad on the other spot); 3 players, the same once the first ball flies.
//  - Buried time bomb: every player present in the volume (checked every 0.25 s, as the step does).
//  - Buried bells (Maxis), 1-2 players: no 10 s limit per bell; only a wrong bell resets.
//  - Buried wisp (Maxis), 1-2 players: its energy never runs out.
//  - Buried sharpshooter: alone the Candy Shop's 20 targets do, 2 players the Candy Shop and Saloon's 39
//    (64 / 45 misses allowed); 3+ players every target.
//  - Origins: vanilla.
// "Players" is the count when the match starts (PC: level.starting_player_count), except TranZit's turbines,
// which go by the players in the game, as on PC.
// Also, offline / System Link: level.onlinegame and level.rankedmatch set as in an online game once the players
// have control. Mob of the Dead, alone: the final flight needs a second player (and the Weasel), so after the
// audio logs (where a solo run ends - the PC timer stops there too) a helper player joins for the ending.
// No zombie health, spawns, drops, points, perks, weapons or random rolls are touched - except that from the round
// the Mob of the Dead helper spawns, the game counts 2 players. On Xbox Live it does nothing.
// Only ZM Core scripts are called; map quest logic is reached through its own level flags, notifies and fields
// (the PC timer replaces map functions, which the console can't; where a step's own check has to see more
// players, Solo-EE gives it what it looks for, at the moment it looks).
#include maps\mp\_utility;
#include common_scripts\utility;

init()
{
    level.bo2sr_solo_ee = "1.4";                        // the speedrun patch reads this; PaP Loader checks the file
    if ( sessionmodeisonlinegame() )
        return;

    // nothing global changes during the map load: the online flags are set in solo_main
    level.solo_done = 0;
    level.solo_n = 1;
    level thread solo_navcards();
    level thread solo_main();
}

solo_main()
{
    flag_wait( "initial_blackscreen_passed" );
    // the online flags, now that every init has run and the players have control
    level.onlinegame = 1;
    level.rankedmatch = 1;
    iprintln( "Solo-EE Offline 1.4 - PC timer fewer-player rules, " + level.solo_n + "p" );

    if ( level.solo_n >= 4 )
        return;

    switch ( tolower( getdvar( "mapname" ) ) )
    {
        case "zm_transit":
            level thread solo_transit_turbines();
            break;
        case "zm_highrise":
            level thread solo_highrise_elevators();
            level thread solo_highrise_floor_symbols();
            level thread solo_highrise_springpads();
            level thread solo_highrise_lion_pads();
            break;
        case "zm_buried":
            level thread solo_buried_time_bomb();
            level thread solo_buried_bells();
            level thread solo_buried_wisp();
            level thread solo_buried_sharpshooter();
            break;
        case "zm_prison":
            level thread solo_prison_final();
            break;
    }

    level waittill( "end_game" );
    level.solo_done = 1;
}

solo_true( v )
{
    return isdefined( v ) && v;
}

// the same entity, or both undefined
solo_same( a, b )
{
    if ( !isdefined( a ) )
        return !isdefined( b );

    if ( !isdefined( b ) )
        return 0;

    return a == b;
}

// Navcards, as the PC timer does at the start on the three Victis maps: for each player, the map's "nav table
// built" and "navcard applied" stats are put in if they aren't yet (Die Rise / Buried / TranZit then spawn the
// table built and need no card). Also the player count the rules go by, taken at the same moment.
solo_navcards()
{
    flag_wait( "initial_players_connected" );
    level.solo_n = getplayers().size;
    m = level.script;

    if ( m != "zm_transit" && m != "zm_highrise" && m != "zm_buried" )
        return;

    map = getsubstr( m, 3 );
    stats = array( "sq_" + map + "_started", "navcard_applied_zm_" + map );

    foreach ( p in getplayers() )
    {
        foreach ( st in stats )
        {
            if ( !p maps\mp\zombies\_zm_stats::get_global_stat( st ) )
            {
                p maps\mp\gametypes_zm\_globallogic_score::initpersstat( st, 0 );
                p maps\mp\zombies\_zm_stats::increment_client_stat( st, 0 );
            }
        }
    }

    // some offline profiles don't keep these stats: say so, rather than let a run find out at the table
    wait 0.1;

    foreach ( p in getplayers() )
    {
        if ( !p maps\mp\zombies\_zm_stats::get_global_stat( stats[1] ) )
            p iprintln( "Solo-EE: this profile didn't keep the navcard stat offline - build the table and use a card" );
    }
}

// TranZit, Maxis steps A and C: two turbines. Alone (the players in the game, as on PC), one turbine in place
// counts for both: it's copied to the second slot, so the step's own count sees two. 2+ players: vanilla.
solo_transit_turbines()
{
    level endon( "end_game" );

    while ( !level.solo_done )
    {
        wait 0.05;

        if ( getplayers().size != 1 || !isdefined( level.sq_progress ) || !isdefined( level.sq_progress["maxis"] ) )
            continue;

        if ( isdefined( level.sq_progress["maxis"]["A_turbine_1"] ) && !isdefined( level.sq_progress["maxis"]["A_turbine_2"] ) )
        {
            level.sq_progress["maxis"]["A_turbine_2"] = level.sq_progress["maxis"]["A_turbine_1"];
            level notify( "turbine_deployed" );
        }

        if ( isdefined( level.sq_progress["maxis"]["C_turbine_1"] ) && !isdefined( level.sq_progress["maxis"]["C_turbine_2"] ) )
        {
            level.sq_progress["maxis"]["C_turbine_2"] = level.sq_progress["maxis"]["C_turbine_1"];
            level.sq_progress["maxis"]["C_screecher_2"] = level.sq_progress["maxis"]["C_screecher_1"];
            level notify( "turbine_deployed" );
        }
    }
}

// Die Rise, first step of both sides: a player on each of the 4 elevators at once. PC: as many elevators held
// as there are players. While that many different elevators have a player on them, all 4 of the step's flags
// are up (it checks them every 0.5 s, as the PC timer's count does); otherwise the flags of empty elevators drop.
solo_highrise_elevators()
{
    level endon( "end_game" );

    if ( !flag_exists( "sq_atd_elevator_activated" ) )
        return;

    names = array( "elevator_bldg1b_trigger", "elevator_bldg1d_trigger", "elevator_bldg3b_trigger", "elevator_bldg3c_trigger" );
    flags = array( "sq_atd_elevator0", "sq_atd_elevator1", "sq_atd_elevator2", "sq_atd_elevator3" );
    trigs = [];

    for ( i = 0; i < names.size; i++ )
        trigs[i] = getent( names[i], "targetname" );

    while ( !flag( "sq_atd_elevator_activated" ) )
    {
        wait 0.05;

        if ( !solo_stage_active( "sq", "atd" ) )
            continue;

        players = getplayers();
        on = [];
        held = 0;

        for ( i = 0; i < trigs.size; i++ )
        {
            if ( !isdefined( trigs[i] ) )
                continue;

            foreach ( p in players )
            {
                if ( isalive( p ) && p istouching( trigs[i] ) )
                {
                    on[i] = 1;
                    held++;
                    break;
                }
            }
        }

        enough = held >= level.solo_n;

        for ( i = 0; i < flags.size; i++ )
        {
            if ( enough && !flag( flags[i] ) )
                flag_set( flags[i] );
            else if ( !enough && !isdefined( on[i] ) && flag( flags[i] ) )
                flag_clear( flags[i] );
        }
    }
}

// Die Rise, both sides: the floor symbols lit in order, 4 of them. PC: as many as there are players, then the
// symbols not lit switch off lit. When that many are lit the step's count is made 4 (its own check, every
// second, then finishes the step as on PC) and the others switch off lit. (The PC timer switches them off at that
// check, up to a second later; until then a wrong symbol there would still reset the order.)
solo_highrise_floor_symbols()
{
    level endon( "end_game" );

    if ( !flag_exists( "sq_atd_drg_puzzle_complete" ) )
        return;

    while ( !flag( "sq_atd_drg_puzzle_complete" ) )
    {
        wait 0.05;

        if ( !isdefined( level.sq_atd_cur_drg ) || level.sq_atd_cur_drg < level.solo_n || level.sq_atd_cur_drg >= 4 )
            continue;

        if ( !solo_stage_active( "sq", "atd" ) || !flag( "sq_atd_elevator_activated" ) )
            continue;

        level.sq_atd_cur_drg = 4;

        foreach ( t in getentarray( "trig_atd_drg_puzzle", "targetname" ) )
        {
            if ( !isdefined( t.drg_active ) || t.drg_active )
                continue;

            t maps\mp\zombies\_zm_utility::disable_trigger();
            symbol = getent( t.target, "targetname" );

            if ( !isdefined( symbol ) || !isdefined( symbol.lit_icon ) )
                continue;

            lit = symbol.lit_icon;
            v = symbol.origin;
            symbol.origin = lit.origin;
            lit.origin = v;
        }

        return;
    }
}

// Die Rise, Richtofen trample steam step: a pad on each of the 4 marked spots. PC: as many pads as there are
// players. When that many are placed, the placed pads fill the empty spots, so the step's own check (every
// second, the same as the PC timer's) sees 4.
solo_highrise_springpads()
{
    level endon( "end_game" );

    if ( !flag_exists( "pts_1_springpads_placed" ) )
        return;

    spots = getstructarray( "pts_ghoul", "targetname" );

    while ( !flag( "pts_1_springpads_placed" ) )
    {
        wait 0.05;

        if ( !solo_stage_active( "sq_1", "pts_1" ) )
            continue;

        placed = [];

        foreach ( s in spots )
        {
            if ( isdefined( s.springpad ) )
                placed[placed.size] = s.springpad;
        }

        if ( placed.size == 0 || placed.size < level.solo_n || placed.size >= spots.size )
            continue;

        k = 0;

        foreach ( s in spots )
        {
            if ( !isdefined( s.springpad ) )
            {
                s.springpad = placed[k % placed.size];
                k++;
            }
        }
    }
}

// Die Rise, Maxis trample steam step (pts_2). Vanilla: a pad on BOTH spots of a pair, a ball put on one of them,
// then a second ball on another full pair - 4 pads. PC (exactly this):
//  - fewer than 4 players: a ball may also go on a pair that is already flinging one (2 players: both balls on
//    the same full pair);
//  - alone: a single pad on any lion spot takes a ball, no pad on the other spot of its pair;
//  - 3 players: the same, once the first ball flies.
// For a single pad the empty spot of its pair gets a hidden stand-in, so the step makes its own prompt, places
// the ball and plays the flinging animation; that empty spot gets no prompt (as on PC). A ball on a pair already
// flinging one is put in by Solo-EE with the step's own effects - the generator, and the reset if its carrier
// then takes or picks up a trample steam - and no second animation (the first ball keeps flinging there).
solo_highrise_lion_pads()
{
    level endon( "end_game" );

    if ( !flag_exists( "pts_2_generator_2_started" ) )
        return;

    spots = getstructarray( "pts_lion", "targetname" );

    if ( spots.size == 0 )
        return;

    told = 0;

    while ( !flag( "pts_2_generator_2_started" ) )
    {
        wait 0.05;

        if ( !solo_stage_active( "sq_2", "pts_2" ) )
            continue;

        single = level.solo_n == 1 || ( level.solo_n == 3 && flag( "pts_2_generator_1_started" ) );

        foreach ( s in spots )
        {
            b = solo_lion_buddy( s );

            if ( !isdefined( b ) )
                continue;

            flinging = solo_lion_flinging( s );

            if ( isdefined( s.solo_stand ) )
            {
                if ( flinging )
                    continue;                   // the animation is bound to it while a ball flies

                if ( !solo_same( s.springpad, s.solo_stand ) || !solo_lion_real( b.springpad ) || !single )
                {
                    // a real pad landed here, or the pad on the other spot went: the stand-in goes
                    if ( solo_same( s.springpad, s.solo_stand ) )
                    {
                        solo_lion_trigs_off( s );
                        s.springpad = undefined;
                    }

                    s.solo_stand delete();
                    s.solo_stand = undefined;
                    continue;
                }

                solo_lion_trigs_off( s );       // no prompt on a spot without a pad
                continue;
            }

            if ( single && !flinging && !isdefined( s.springpad ) && solo_lion_real( b.springpad ) )
            {
                s.solo_stand = solo_lion_proxy( s.origin, s.angles, b.springpad );
                s.springpad = s.solo_stand;

                if ( !told )
                {
                    told = 1;
                    iprintln( "Solo-EE: one trample steam takes a ball - no pad needed on the other spot" );
                }
            }
        }

        // PC, 3 players: when a ball goes in, whoever is holding a ball gets a prompt on every other pad
        g1 = flag( "pts_2_generator_1_started" );

        if ( g1 && !solo_true( level.solo_g1_seen ) )
        {
            level.solo_g1_seen = 1;

            if ( level.solo_n == 3 )
                solo_lion_gen1_prompts( spots );
        }
        else if ( !g1 )
            level.solo_g1_seen = 0;

        solo_lion_prompts( spots );
    }

    foreach ( s in spots )
        solo_lion_mine_off( s, undefined );
}

solo_lion_buddy( s )
{
    if ( isdefined( s.springpad_buddy ) )
        return s.springpad_buddy;

    if ( isdefined( s.script_string ) )
        return getstruct( s.script_string, "script_noteworthy" );

    return undefined;
}

// a ball is on this pair
solo_lion_flinging( s )
{
    b = solo_lion_buddy( s );
    return isdefined( s.which_ball ) || isdefined( b ) && isdefined( b.which_ball );
}

// a real trample steam (not a stand-in)
solo_lion_real( pad )
{
    return isdefined( pad ) && !solo_true( pad.solo_proxy );
}

// a stand-in trample steam: the same model, hidden
solo_lion_proxy( origin, angles, like )
{
    m = spawn( "script_model", origin );
    m.angles = angles;

    if ( isdefined( like.model ) && like.model != "" )
        m setmodel( like.model );

    m.solo_proxy = 1;
    m hide();
    return m;
}

// the step's ball prompts on this spot (as its own cleanup does)
solo_lion_trigs_off( s )
{
    if ( !isdefined( s.pts_putdown_trigs ) || s.pts_putdown_trigs.size == 0 )
        return;

    foreach ( t in s.pts_putdown_trigs )
    {
        if ( isdefined( t ) )
            t delete();
    }

    s.pts_putdown_trigs = [];
}

// Solo-EE's own ball prompts, where the PC rules give one and the step doesn't: on a pair already flinging a
// ball (the step never prompts there), and the 3-player prompts made when the first ball flies (kept while the
// pad is there, as the step's are).
solo_lion_prompts( spots )
{
    foreach ( p in getplayers() )
    {
        if ( !solo_true( p.zm_sq_has_ball ) )
        {
            foreach ( s in spots )
                solo_lion_mine_off( s, p );

            continue;
        }

        foreach ( s in spots )
        {
            mine = undefined;

            if ( isdefined( s.solo_trigs ) )
                mine = s.solo_trigs[p.characterindex];

            want = solo_lion_wants_prompt( s, p, isdefined( mine ) );

            if ( want && !isdefined( mine ) )
                solo_lion_prompt( s, p );
            else if ( !want && isdefined( mine ) )
                solo_lion_mine_off( s, p );
        }
    }
}

solo_lion_wants_prompt( s, p, have )
{
    b = solo_lion_buddy( s );

    if ( !isdefined( b ) || !isdefined( s.springpad ) )
        return 0;

    if ( solo_lion_flinging( s ) )
        return 1;

    if ( !have || isdefined( s.solo_stand ) || !isdefined( b.springpad ) )
        return 0;

    // a 3-player prompt: kept unless the step has its own there
    return !( isdefined( s.pts_putdown_trigs ) && isdefined( s.pts_putdown_trigs[p.characterindex] ) );
}

solo_lion_gen1_prompts( spots )
{
    foreach ( p in getplayers() )
    {
        if ( !solo_true( p.zm_sq_has_ball ) )
            continue;

        foreach ( s in spots )
        {
            b = solo_lion_buddy( s );

            if ( !isdefined( b ) || !isdefined( s.springpad ) || isdefined( s.solo_stand ) || !isdefined( b.springpad ) || solo_lion_flinging( s ) )
                continue;

            if ( isdefined( s.pts_putdown_trigs ) && isdefined( s.pts_putdown_trigs[p.characterindex] ) )
                continue;

            if ( isdefined( s.solo_trigs ) && isdefined( s.solo_trigs[p.characterindex] ) )
                continue;

            solo_lion_prompt( s, p );
        }
    }
}

solo_lion_prompt( s, p )
{
    t = spawn( "trigger_radius_use", s.origin, 0, 16, 70 );
    t setcursorhint( "HINT_NOICON" );
    t sethintstring( "Press ^3[{+activate}]^7 to place the ball" );
    t triggerignoreteam();
    t usetriggerrequirelookat();
    p clientclaimtrigger( t );
    t.owner = p;

    if ( !isdefined( s.solo_trigs ) )
        s.solo_trigs = [];

    s.solo_trigs[p.characterindex] = t;
    p thread solo_lion_place( t, s );
}

// one player's (or, with no player, every) Solo-EE prompt on this spot
solo_lion_mine_off( s, p )
{
    if ( !isdefined( s.solo_trigs ) )
        return;

    if ( !isdefined( p ) )
    {
        foreach ( t in s.solo_trigs )
        {
            if ( isdefined( t ) )
                t delete();
        }

        s.solo_trigs = [];
        return;
    }

    if ( isdefined( s.solo_trigs[p.characterindex] ) )
    {
        s.solo_trigs[p.characterindex] delete();
        arrayremoveindex( s.solo_trigs, p.characterindex, 1 );
    }
}

// the ball goes in: what the step does when its own prompt is used (zm_highrise_sq_pts place_ball_think, with
// the PC timer's fewer-player version: the other prompts on the pair stay), and its reset watch on the carrier
solo_lion_place( t, s )
{
    self endon( "disconnect" );
    t endon( "delete" );
    t endon( "death" );
    t waittill( "trigger" );

    if ( !solo_true( self.zm_sq_has_ball ) || !isdefined( s.springpad ) )
        return;

    b = solo_lion_buddy( s );
    solo_lion_mine_off( s, self );
    self.zm_sq_has_ball = undefined;
    s.which_ball = self.which_ball;
    self notify( "zm_sq_ball_used" );
    s.zm_pts_animating = 1;
    b.zm_pts_animating = 1;
    flag_set( "pts_2_generator_" + level.current_generator + "_started" );
    s.which_generator = level.current_generator;
    level.current_generator++;

    if ( !isdefined( b.springpad ) )
        b.springpad = s.springpad;

    if ( isdefined( self.t_putdown_ball ) )
        self.t_putdown_ball delete();

    level thread solo_lion_reset_watch( self, s );
}

// zm_highrise_sq_pts pts_putdown_trigs_springpad_delete_watcher / pts_reset_ball: if the carrier then takes,
// picks up or loses a trample steam (or dies or leaves), the ball on this pair resets. If the pad itself is
// deleted first, the watch ends quietly (as the step's does).
solo_lion_reset_watch( player, s )
{
    pad = s.springpad;
    pad endon( "delete" );
    pad endon( "death" );
    player waittill_any( "death", "disconnect", "equip_springpad_zm_taken", "equip_springpad_zm_pickup" );
    solo_lion_trigs_off( s );
    b = solo_lion_buddy( s );
    solo_lion_trigs_off( b );

    if ( !isdefined( s.which_ball ) )
    {
        if ( !isdefined( b.which_ball ) )
            return;

        s = b;
    }

    s.sq_pickup_reset = 1;
    s.which_ball notify( "sq_pickup_reset" );
    m_anim = getent( "trample_gen_" + s.script_noteworthy, "targetname" );

    if ( isdefined( m_anim ) )
    {
        playfx( level._effect["sidequest_flash"], m_anim gettagorigin( "fxanim_zom_highrise_trample_gen1_jnt" ) );
        m_anim delete();
    }

    flag_clear( "pts_2_generator_" + s.which_generator + "_started" );
    level.current_generator--;
    s.which_ball = undefined;
}

// Mob of the Dead, alone (a solo run ends at the audio logs, on PC too): the final flight (the afterlife plane, after the warden's audio logs) only takes off
// with 2+ players, and one of them must be Arlington (the Weasel) - with 2+ players the game always gives
// someone Arlington. Once the last audio log is done, a helper player joins: it spawns at the next round,
// takes no damage and zombies ignore it until the bridge. Then it plays its part in the showdown: if you're
// the Weasel, take it down (the good ending); if it's the Weasel, beat it (the bad ending). On the bridge it
// can't get itself up out of afterlife, so it's brought back. Needs a free player slot: if there's none
// (some offline lobbies), the corner says so - start the game from a System Link lobby instead.
solo_prison_final()
{
    level endon( "end_game" );

    if ( !flag_exists( "quest_completed_thrice" ) || !isdefined( level.gamedifficulty ) || level.gamedifficulty == 0 )
        return;                                 // Easy has no final flight

    flag_wait( "quest_completed_thrice" );

    // stage two makes the headphones for the audio logs and deletes them after the last one
    while ( !isdefined( level.m_headphones ) )
        wait 1;

    while ( isdefined( level.m_headphones ) )
        wait 1;

    if ( getplayers().size > 1 )
        return;                                 // 2+ players: the game's own final

    for (;;)
    {
        bot = addtestclient();

        if ( isdefined( bot ) )
        {
            bot.solo_helper = 1;
            bot.pers["isBot"] = 1;
            level.solo_helper = bot;
            bot thread solo_prison_helper();
            iprintln( "Solo-EE: a helper joins for the final flight - it spawns next round" );
            return;
        }

        iprintlnbold( "Solo-EE: the final flight needs a second player slot - start the game from a System Link lobby" );
        wait 30;

        if ( getplayers().size > 1 )
            return;
    }
}

solo_prison_helper()
{
    self endon( "disconnect" );
    self waittill( "spawned_player" );
    self.ignoreme = 1;
    self.overrideplayerdamage = ::solo_no_damage;
    iprintln( "Solo-EE: the helper is in - board the final flight" );
    level waittill( "stage_final" );

    // the bridge: it plays its part now
    self.overrideplayerdamage = undefined;
    self.ignoreme = 0;

    for ( t = 0; t < 1200; t++ )
    {
        if ( solo_true( self.afterlife ) && isdefined( self.e_afterlife_corpse ) )
        {
            wait 6;                             // the crash shellshock

            if ( solo_true( self.afterlife ) && isdefined( self.e_afterlife_corpse ) )
                self.e_afterlife_corpse notify( "player_revived", self );

            return;
        }

        wait 0.1;
    }
}

solo_no_damage( einflictor, eattacker, idamage, idflags, smeansofdeath, sweapon, vpoint, vdir, shitloc, psoffsettime )
{
    return 0;
}

// Buried, Richtofen time bomb warp: all 4 players in the volume. PC: every player present. The step checks
// every 0.25 s; Solo-EE checks in the same frames, right after it (so the readiness changes at the same moments
// as on PC), while the step's check is running.
solo_buried_time_bomb()
{
    level endon( "end_game" );

    if ( !flag_exists( "sq_tpo_players_in_position_for_time_warp" ) || !flag_exists( "sq_tpo_time_bomb_in_valid_location" ) )
        return;

    for (;;)
    {
        if ( flag_exists( "sq_tpo_generator_powered" ) && flag( "sq_tpo_generator_powered" ) )
            return;

        // the step starts its check in the frame it sets this flag
        flag_wait( "sq_tpo_time_bomb_in_valid_location" );
        solo_tpo_follow();
        flag_waitopen( "sq_tpo_time_bomb_in_valid_location" );
    }
}

solo_tpo_follow()
{
    level endon( "sq_tpo_stop_checking_time_bomb_volume" );
    vol = getent( "sq_tpo_timebomb_volume", "targetname" );

    if ( !isdefined( vol ) )
        return;

    for (;;)
    {
        waittillframeend;
        players = getplayers();
        n = 0;

        foreach ( p in players )
        {
            if ( p istouching( vol ) )
                n++;
        }

        if ( n > 0 && n == players.size && isdefined( level._time_bomb ) )
        {
            level._time_bomb.functionality_override = 1;
            flag_set( "sq_tpo_players_in_position_for_time_warp" );
        }

        wait 0.25;
    }
}

// Buried, Maxis bells (sq_ip with Maxis' tower): the board shows a bell, it must be rung within 10 s, then the
// next. PC, 1-2 players: no time limit, only a wrong bell resets. The step's 10 s limit is in its own bell
// thread, which nothing outside can hold back, so for 1-2 players Solo-EE runs the bells itself, exactly as the
// step does minus the limit: when the board is used, the step's own run is stopped before it shows the first
// bell (its board prompt stays hidden while Solo-EE's run is on), and Solo-EE shows the bells in a random order
// with the step's own timing. The bells themselves are still the step's (green, the error ring, a wrong bell
// resetting the step); when all are rung the step finishes as it would.
solo_buried_bells()
{
    level endon( "end_game" );

    if ( level.solo_n > 2 || !flag_exists( "sq_ip_puzzle_complete" ) || !flag_exists( "sq_is_max_tower_built" ) )
        return;

    level.solo_bp_synth_t = -1;
    told = 0;

    while ( !flag( "sq_ip_puzzle_complete" ) )
    {
        // the board's prompt is up (the step is waiting for it)
        while ( !( solo_stage_active( "sq", "ip" ) && flag( "sq_is_max_tower_built" ) && isdefined( level.t_start ) && !solo_true( level.t_start.trigger_off ) ) )
        {
            if ( flag( "sq_ip_puzzle_complete" ) )
                return;

            wait 0.05;
        }

        if ( !told )
        {
            told = 1;
            iprintln( "Solo-EE: the bells have no time limit (" + level.solo_n + "p, as on PC) - a wrong bell still resets" );
        }

        // used: the step deletes its prompt and, two network frames later, would show the first bell
        while ( isdefined( level.t_start ) )
            wait 0.05;

        if ( flag( "sq_ip_puzzle_complete" ) || !solo_stage_active( "sq", "ip" ) )
            continue;

        solo_bp_stop_step();
        level.solo_bp_running = 1;
        level thread solo_bp_hide_board();
        level thread solo_bp_wrong_watch();
        tags = [];

        foreach ( s in getstructarray( "sq_bp_button", "targetname" ) )
            tags[tags.size] = s.script_string;

        level thread solo_bp_run( array_randomize( tags ) );
        r = level waittill_any_return( "solo_bp_done", "solo_bp_failed", "end_game" );
        level notify( "solo_bp_stop" );

        if ( r == "solo_bp_done" )
        {
            flag_set( "sq_ip_puzzle_complete" );

            foreach ( s in getstructarray( "sq_bp_button", "targetname" ) )
            {
                if ( isdefined( s.trig ) )
                    s.trig delete();
            }

            // the step's waiting run returns; it then clears the board and completes, as after its own last bell
            solo_bp_stop_step();
            level.solo_bp_running = 0;
            wait 0.05;

            if ( isdefined( level.t_start ) )
                level.t_start delete();

            return;
        }

        // a wrong bell: the step resets (clears the board, 5 network frames, its prompt again)
        level.solo_bp_running = 0;

        for ( i = 0; i < 5; i++ )
            maps\mp\zombies\_zm_utility::wait_network_frame();

        waittillframeend;

        if ( isdefined( level.t_start ) )
            level.t_start trigger_on_proc();
    }
}

// ends the step's own run of the bells (a notify only its run and its bell thread listen to), marked so
// Solo-EE's own watch doesn't count it as a wrong bell
solo_bp_stop_step()
{
    level.solo_bp_synth_t = gettime();
    level notify( "sq_bp_wrong_button" );
}

solo_bp_run( tags )
{
    level endon( "solo_bp_stop" );
    level endon( "end_game" );

    foreach ( tag in tags )
    {
        maps\mp\zombies\_zm_utility::wait_network_frame();
        maps\mp\zombies\_zm_utility::wait_network_frame();

        // as zm_buried_sq_ip sq_bp_set_current_bulb, without its 10 s limit
        if ( isdefined( level.m_sq_bp_active_light ) )
            level.str_sq_bp_active_light = "";

        cf = "buried_sq_bp_" + tag;
        level setclientfield( cf, 0 );
        maps\mp\zombies\_zm_utility::wait_network_frame();
        level setclientfield( cf, 1 );
        level.m_sq_bp_active_light = cf;
        level.str_sq_bp_active_light = tag;
        level waittill( "sq_bp_correct_button" );
    }

    level notify( "solo_bp_done" );
}

solo_bp_wrong_watch()
{
    level endon( "solo_bp_stop" );
    level endon( "end_game" );

    for (;;)
    {
        level waittill( "sq_bp_wrong_button" );

        if ( gettime() != level.solo_bp_synth_t )
        {
            level notify( "solo_bp_failed" );
            return;
        }
    }
}

// while Solo-EE runs the bells, the step's board prompt (it makes a new one 5 network frames after its run is
// stopped) stays hidden; if it's used anyway in the frame it appears, the step's new run is stopped too
solo_bp_hide_board()
{
    level endon( "end_game" );
    seen = 0;

    while ( solo_true( level.solo_bp_running ) )
    {
        if ( isdefined( level.t_start ) )
        {
            seen = 1;

            if ( !solo_true( level.t_start.trigger_off ) )
                level.t_start trigger_off_proc();
        }
        else if ( seen )
        {
            seen = 0;
            solo_bp_stop_step();
        }

        wait 0.05;
    }
}

// Buried, Maxis wisp: its energy drops each second with no zombie near it, and at 0 the step fails. PC, 1-2
// players: the energy is kept full.
solo_buried_wisp()
{
    level endon( "end_game" );

    if ( level.solo_n > 2 )
        return;

    for (;;)
    {
        wait 0.05;
        w = level.vh_wisp;

        if ( isdefined( w ) && isdefined( w.n_sq_max_energy ) )
            w.n_sq_energy = w.n_sq_max_energy;
    }
}

// Buried, sharpshooter: any target that times out fails the try. PC: alone, 64 of the 84 may time out (the
// Candy Shop's 20 must be hit), 2 players 45 (Candy Shop and Saloon, 39), 3+ none. Each time a target sets the
// "missed" flag it's counted, and cleared again while the count is within what's allowed. The count starts again
// with each try (the fountain).
solo_buried_sharpshooter()
{
    level endon( "end_game" );

    if ( !flag_exists( "sq_ows_target_missed" ) || !flag_exists( "sq_ows_start" ) )
        return;

    allowed = 0;

    if ( level.solo_n == 1 )
        allowed = 84 - 20;
    else if ( level.solo_n == 2 )
        allowed = 84 - 39;

    if ( allowed == 0 )
        return;

    level.solo_ows_misses = 0;
    level thread solo_ows_try_watch();

    for (;;)
    {
        level waittill( "sq_ows_target_missed" );

        if ( !flag( "sq_ows_target_missed" ) )
            continue;                           // a clear, not a miss

        level.solo_ows_misses++;

        if ( level.solo_ows_misses <= allowed )
            flag_clear( "sq_ows_target_missed" );
    }
}

solo_ows_try_watch()
{
    level endon( "end_game" );

    for (;;)
    {
        level waittill( "sq_ows_start" );

        if ( flag( "sq_ows_start" ) )
            level.solo_ows_misses = 0;
    }
}

// _zm_sidequests: a stage is running while its quest's active_stage is the stage's number
solo_stage_active( sq, st )
{
    if ( !isdefined( level._zombie_sidequests ) || !isdefined( level._zombie_sidequests[sq] ) )
        return 0;

    q = level._zombie_sidequests[sq];

    if ( !isdefined( q.stages ) || !isdefined( q.stages[st] ) || !isdefined( q.active_stage ) )
        return 0;

    return q.active_stage == q.stages[st].stage_number;
}
