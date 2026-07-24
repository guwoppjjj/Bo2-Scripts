//==============================================================================
// BO2 - Wheelspin (Good + Bad combined)
// Usage: bind 8 "wheelspin"
// Full center wheel animation — active event banners bottom-left (BO1 wheel style, bo2-hud-layout.gsc)
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

init()
{
    // Animation layer (4000+) — kept separate from event/timer HUD (2000+) to prevent flicker
    level.wheelspin_sort_wheel = 4000;
    level.wheelspin_sort_indicator = 4001;
    level.wheelspin_sort_spark = 3900;
    level.wheelspin_spark_max_active = 8;
    level.wheelspin_wheel_scale = 2.2;
    level.wheelspin_wheel_scale_final = 2.65;
    level.wheelspin_indicator_scale = 1.3;
    level.wheelspin_indicator_y = -34;

    level.bo2_isPapBlockedForPlayer = ::bo2_isPapBlockedForPlayer;

    level thread onPlayerConnect();
}

bo2_isPapBlockedForPlayer(player)
{
    if(!isDefined(player))
        return false;

    if(isDefined(player.bo2_weapon_event_block_pap) && player.bo2_weapon_event_block_pap)
        return true;

    if(isDefined(player.weapon_roulette_active) && player.weapon_roulette_active)
        return true;

    if(isDefined(player.original_weapons))
        return true;

    if(isDefined(player.weapon_jam_active) && player.weapon_jam_active)
        return true;

    return false;
}

onPlayerConnect()
{
    level endon("game_ended");
    for(;;)
    {
        level waittill("connected", player);
        player thread setupWheelspinCommands();
        player thread initPlayerEventVars();
        player thread initPlayerGoodEventVars();
        player thread initPlayerWheelspinStack();
    }
}

initPlayerWheelspinStack()
{
    self endon("disconnect");
    self.wheelspin_active_events = [];
    self.wheelspin_event_huds = [];
    self.wheelspin_next_event_id = 0;
    self.wheelspin_pending_count = 0;
    self thread wheelspinBannerLayoutMonitor();
    self thread wheelspinAnimQueue();
    self thread wheelspinDeathCleanup();
}

wheelspinAnimQueue()
{
    self endon("disconnect");
    level endon("game_ended");
    
    for(;;)
    {
        while(isDefined(self.wheelspin_pending_count) && self.wheelspin_pending_count > 0)
        {
            if(self.wheelspin_pending_count > 1)
                self iprintln("^3Wheelspin queued: " + (self.wheelspin_pending_count - 1) + " waiting");
            
            self.wheelspin_pending_count--;
            if(isDefined(level.bo2_viewerSentChat))
                self [[level.bo2_viewerSentChat]]("Wheelspin");
            else
                self iprintln("^7Viewer sent ^6Wheelspin");
            self runWheelspin();
        }
        
        self waittill("wheelspin_requested");
    }
}

wheelspinDeathCleanup()
{
    self endon("disconnect");
    
    for(;;)
    {
        self waittill("death");
        self thread stopAllEvents();
        self thread stopAllGoodEvents();
        self clearWheelspinStack();
    }
}

wheelspin_eventHudY(slot)
{
    if(isDefined(level.bo2_wheelspinEventHudY))
        return [[level.bo2_wheelspinEventHudY]](slot);

    return 0 - (60 + (slot * 22));
}

wheelspin_applyEventBannerLayout(hud, slot)
{
    if(isDefined(level.bo2_applyWheelspinEventHud))
    {
        [[level.bo2_applyWheelspinEventHud]](hud, slot);
        return;
    }

    hud.alignX = "left";
    hud.alignY = "bottom";
    hud.horzAlign = "user_left";
    hud.vertAlign = "user_bottom";
    hud.x = 10;
    hud.y = wheelspin_eventHudY(slot);
    hud.fontScale = 1.35;
    hud.foreground = true;
    hud.hidewheninmenu = true;
    hud.archived = 0;
    hud.alpha = 1;
    hud.sort = 2000 + slot;
}

wheelspin_countEventHuds()
{
    c = 0;

    if(!isDefined(self.wheelspin_event_huds))
        return 0;

    ids = getArrayKeys(self.wheelspin_event_huds);

    for(i = 0; i < ids.size; i++)
    {
        if(isDefined(self.wheelspin_event_huds[ids[i]]))
            c++;
    }

    return c;
}

wheelspin_repositionLeftBanners()
{
    if(!isDefined(self.wheelspin_event_huds))
        return;

    slot = 0;

    if(isDefined(self.wheelspin_active_events))
    {
        for(i = 0; i < self.wheelspin_active_events.size; i++)
        {
            event_id = self.wheelspin_active_events[i].id;

            if(!isDefined(self.wheelspin_event_huds[event_id]))
                continue;

            hud = self.wheelspin_event_huds[event_id];
            if(!isDefined(hud))
                continue;

            wheelspin_applyEventBannerLayout(hud, slot);
            slot++;
        }
    }
}

wheelspin_destroyEventHud(event_id)
{
    if(!isDefined(self.wheelspin_event_huds) || !isDefined(self.wheelspin_event_huds[event_id]))
        return;

    self.wheelspin_event_huds[event_id] destroy();
    self.wheelspin_event_huds[event_id] = undefined;
}

wheelspin_createEventHUD(event_id, text, color, duration, is_good)
{
    if(!isDefined(duration) || duration <= 0)
        return;

    if(!isDefined(self.wheelspin_event_huds))
        self.wheelspin_event_huds = [];

    slot = wheelspin_countEventHuds();

    hud = newClientHudElem(self);
    wheelspin_applyEventBannerLayout(hud, slot);

    text_color = "^2";
    layout = level.bo2_layout;

    if(isDefined(layout) && isDefined(layout.msg_color_good))
        text_color = layout.msg_color_good;

    if(!isDefined(is_good) || !is_good)
    {
        text_color = "^1";

        if(isDefined(layout) && isDefined(layout.msg_color_bad))
            text_color = layout.msg_color_bad;
    }

    hud setText(text_color + text + " ^7(" + duration + "s)");

    self.wheelspin_event_huds[event_id] = hud;
    wheelspin_repositionLeftBanners();
    self thread wheelspin_updateEventHUDCountdown(event_id, hud, text_color, text, duration);
}

wheelspin_updateEventHUDCountdown(event_id, hud, text_color, base_text, duration)
{
    self endon("disconnect");
    self endon("death");
    self endon("wheelspin_timer_stop_" + event_id);

    if(!isDefined(duration) || duration <= 0)
        return;

    for(i = duration; i >= 0; i--)
    {
        if(!isDefined(self.wheelspin_event_huds[event_id]) || self.wheelspin_event_huds[event_id] != hud)
            return;

        if(isDefined(hud))
            hud setText(text_color + base_text + " ^7(" + i + "s)");

        wait 1;
    }

    self removeWheelspinActiveEventById(event_id);
}

getWheelspinEventLabel(event_name)
{
    switch(event_name)
    {
        case "4x Points (30s)":
            return "4x Points";
        case "No Target (30s)":
            return "No Target";
        case "God Mode (30s)":
            return "God Mode";
        case "Speed Boost (45s)":
            return "Speed Boost";
        case "Infinite Ammo (60s)":
            return "Infinite Ammo";
        case "All Perks + 10k Points":
            return "All Perks + 10k";
        case "Random Points (1k-100k)":
            return "Random Points";
        case "Slow Motion (15s)":
            return "Slow Motion";
        default:
            return event_name;
    }
}

isWheelspinGoodEvent(event_name)
{
    switch(event_name)
    {
        case "4x Points (30s)":
        case "All Perks + 10k Points":
        case "No Target (30s)":
        case "God Mode (30s)":
        case "Speed Boost (45s)":
        case "Infinite Ammo (60s)":
        case "Random Points (1k-100k)":
        case "Weapon Upgrade":
        case "Powerup Bonanza":
            return true;
        default:
            return false;
    }
}

addWheelspinActiveEvent(event_name, duration)
{
    if(!isDefined(self.wheelspin_active_events))
        self.wheelspin_active_events = [];

    if(!isDefined(self.wheelspin_next_event_id))
        self.wheelspin_next_event_id = 0;

    self removeOneWheelspinActiveEvent(event_name);
    self wheelspinCleanupLegacyEventHUD();

    entry = spawnStruct();
    entry.id = self.wheelspin_next_event_id;
    self.wheelspin_next_event_id++;
    entry.name = event_name;
    entry.time_left = duration;
    entry.is_good = self isWheelspinGoodEvent(event_name);
    self.wheelspin_active_events[self.wheelspin_active_events.size] = entry;

    layout = level.bo2_layout;
    good_color = (0, 1, 0);
    bad_color = (1, 0, 0);

    if(isDefined(layout))
    {
        if(isDefined(layout.event_good_color))
            good_color = layout.event_good_color;
        if(isDefined(layout.event_bad_color))
            bad_color = layout.event_bad_color;
    }

    label = getWheelspinEventLabel(event_name);

    self wheelspin_createEventHUD(entry.id, label, good_color, duration, entry.is_good);
}

removeWheelspinActiveEventById(event_id)
{
    if(!isDefined(self.wheelspin_active_events))
        return;

    self notify("wheelspin_timer_stop_" + event_id);
    self wheelspin_destroyEventHud(event_id);

    new_list = [];

    for(i = 0; i < self.wheelspin_active_events.size; i++)
    {
        if(self.wheelspin_active_events[i].id != event_id)
            new_list[new_list.size] = self.wheelspin_active_events[i];
    }

    self.wheelspin_active_events = new_list;
    wheelspin_repositionLeftBanners();
}

removeOneWheelspinActiveEvent(event_name)
{
    if(!isDefined(self.wheelspin_active_events))
        return;

    new_list = [];

    for(i = 0; i < self.wheelspin_active_events.size; i++)
    {
        if(self.wheelspin_active_events[i].name == event_name)
        {
            self notify("wheelspin_timer_stop_" + self.wheelspin_active_events[i].id);
            self wheelspin_destroyEventHud(self.wheelspin_active_events[i].id);
            continue;
        }

        new_list[new_list.size] = self.wheelspin_active_events[i];
    }

    self.wheelspin_active_events = new_list;
    wheelspin_repositionLeftBanners();
}

endWheelspinEvent(event_name)
{
    self removeOneWheelspinActiveEvent(event_name);
}

wheelspin_destroyAllEventHuds()
{
    if(!isDefined(self.wheelspin_event_huds))
        return;

    ids = getArrayKeys(self.wheelspin_event_huds);

    for(i = 0; i < ids.size; i++)
    {
        if(isDefined(self.wheelspin_event_huds[ids[i]]))
            self.wheelspin_event_huds[ids[i]] destroy();
    }

    self.wheelspin_event_huds = [];
}

clearWheelspinStack()
{
    if(isDefined(self.wheelspin_active_events))
    {
        for(i = 0; i < self.wheelspin_active_events.size; i++)
            self notify("wheelspin_timer_stop_" + self.wheelspin_active_events[i].id);
    }

    self.wheelspin_active_events = [];
    self wheelspinCleanupLegacyEventHUD();
    self wheelspin_destroyAllEventHuds();
}

wheelspinBannerLayoutMonitor()
{
    self endon("disconnect");

    for(;;)
    {
        self waittill("wheelspin_reposition_banners");
        wheelspin_repositionLeftBanners();
    }
}

getWheelspinEventDuration(event_name)
{
    switch(event_name)
    {
        case "4x Points (30s)":
            return 30;
        case "All Perks + 10k Points":
            return 3;
        case "Random Points (1k-100k)":
            return 3;
        case "No Target (30s)":
            return 30;
        case "God Mode (30s)":
            return 30;
        case "Speed Boost (45s)":
            return 45;
        case "Infinite Ammo (60s)":
            return 60;
        case "Weapon Upgrade":
            return 3;
        case "Powerup Bonanza":
            return 3;
        case "One Hit Mode":
            return 60;
        case "Drunk Mode":
            return 45;
        case "Hyperactive Mode":
            return 30;
        case "Red Light Green Light":
            return 60;
        case "Strobe Light":
            return 50;
        case "FPS Lag":
            return 30;
        case "Slow Motion (15s)":
            return 15;
        case "Weapon Jam":
            return 40;
        case "Weapon Roulette":
            return 120;
        case "Infinite Recoil":
            return 40;
        case "Earthquake":
            return 35;
        case "Lightning Storm":
            return 20;
        default:
            return 30;
    }
}

setupWheelspinCommands()
{
    self endon("disconnect");
    level endon("game_ended");
    
    self thread wheelspin_listener();
}

wheelspin_listener()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("wheelspin_notify", "wheelspin");
    
    for(;;)
    {
        self waittill("wheelspin_notify");
        
        if(!isDefined(self.wheelspin_pending_count))
            self.wheelspin_pending_count = 0;
        
        self.wheelspin_pending_count++;
        self notify("wheelspin_requested");
    }
}

initPlayerEventVars()
{
    self.event_active = false;
    self.one_hit_active = false;
    self.drunk_active = false;
    self.hyperactive_active = false;
    self.red_light_active = false;
    self.strobe_active = false;
    self.fps_lag_active = false;
    self.weapon_jam_active = false;
    self.weapon_roulette_active = false;
    self.infinite_recoil_active = false;
    self.earthquake_active = false;
    self.lightning_storm_active = false;
    self.slowgame_active = false;
}

initPlayerGoodEventVars()
{
    self.good_event_active = false;
    self.quad_points_active = false;
    self.notarget_active = false;
    self.god_mode_active = false;
    self.speed_boost_active = false;
    self.infinite_ammo_active = false;
    self.double_damage_active = false;
}

runWheelspin()
{
    self endon("disconnect");
    level endon("game_ended");

    event_options = [];
    // Good
    event_options[0] = "4x Points (30s)";
    event_options[1] = "All Perks + 10k Points";
    event_options[2] = "No Target (30s)";
    event_options[3] = "God Mode (30s)";
    event_options[4] = "Speed Boost (45s)";
    event_options[5] = "Infinite Ammo (60s)";
    event_options[6] = "Random Points (1k-100k)";
    event_options[7] = "Weapon Upgrade";
    event_options[8] = "Powerup Bonanza";
    // Bad
    event_options[9] = "One Hit Mode";
    event_options[10] = "Drunk Mode";
    event_options[11] = "Hyperactive Mode";
    event_options[12] = "Red Light Green Light";
    event_options[13] = "Strobe Light";
    event_options[14] = "FPS Lag";
    event_options[15] = "Weapon Jam";
    event_options[16] = "Weapon Roulette";
    event_options[17] = "Infinite Recoil";
    event_options[18] = "Earthquake";
    event_options[19] = "Lightning Storm";
    event_options[20] = "Slow Motion (15s)";

    self playLocalSound("zmb_powerup_grabbed");
    self createEventSpinWheel(event_options);
}

wheelspin_KillSparkOverlays()
{
    if(!isDefined(self.wheelspin_spark_overlays))
        return;

    for(i = 0; i < self.wheelspin_spark_overlays.size; i++)
    {
        if(isDefined(self.wheelspin_spark_overlays[i]))
            self.wheelspin_spark_overlays[i] destroy();
    }

    self.wheelspin_spark_overlays = [];
}

wheelspin_SparkSort()
{
    if(isDefined(level.wheelspin_sort_spark))
        return level.wheelspin_sort_spark;

    return 3900;
}

wheelspin_SparkMaxActive()
{
    if(isDefined(level.wheelspin_spark_max_active))
        return level.wheelspin_spark_max_active;

    return 8;
}

wheelspin_SparkTrimPool()
{
    max_active = wheelspin_SparkMaxActive();

    if(!isDefined(self.wheelspin_spark_overlays))
        return;

    while(self.wheelspin_spark_overlays.size > max_active)
    {
        old = self.wheelspin_spark_overlays[0];

        if(isDefined(old))
            old destroy();

        new_list = [];

        for(i = 1; i < self.wheelspin_spark_overlays.size; i++)
        {
            if(isDefined(self.wheelspin_spark_overlays[i]))
                new_list[new_list.size] = self.wheelspin_spark_overlays[i];
        }

        self.wheelspin_spark_overlays = new_list;
    }
}

wheelspin_SparkBox(x, y, w, h, r, g, b)
{
    if(!isDefined(self.wheelspin_spark_overlays))
        self.wheelspin_spark_overlays = [];

    self wheelspin_SparkTrimPool();

    e = newClientHudElem(self);
    e.alignX = "center";
    e.alignY = "middle";
    e.horzAlign = "center";
    e.vertAlign = "middle";
    e.x = x;
    e.y = y;
    e.sort = wheelspin_SparkSort();
    e.alpha = 0;
    e.archived = 0;
    e.foreground = true;
    e.hidewheninmenu = true;
    e setShader("white", w, h);
    e.color = (r, g, b);
    self.wheelspin_spark_overlays[self.wheelspin_spark_overlays.size] = e;
    return e;
}

wheelspin_KillSparkDelayed(elem, delay)
{
    self endon("disconnect");
    wait delay;

    if(isDefined(elem))
        elem destroy();
}

wheelspin_Sparks()
{
    self endon("disconnect");
    self endon("wheelspin_sparks_stop");

    for(i = 0; i < 3; i++)
    {
        ox = randomint(240) - 120;
        oy = randomint(100) - 50;
        w = 2 + randomint(5);
        h = 6 + randomint(12);
        palette = randomint(8);
        spark_r = 1.0;
        spark_g = 0.85;
        spark_b = 0.0;

        if(palette == 0)
        {
            spark_r = 1.0;
            spark_g = 0.0;
            spark_b = 0.0;
        }
        else if(palette == 1)
        {
            spark_r = 1.0;
            spark_g = 0.55;
            spark_b = 0.0;
        }
        else if(palette == 2)
        {
            spark_r = 1.0;
            spark_g = 1.0;
            spark_b = 0.0;
        }
        else if(palette == 3)
        {
            spark_r = 0.2;
            spark_g = 1.0;
            spark_b = 0.3;
        }
        else if(palette == 4)
        {
            spark_r = 0.0;
            spark_g = 0.85;
            spark_b = 1.0;
        }
        else if(palette == 5)
        {
            spark_r = 0.65;
            spark_g = 0.0;
            spark_b = 1.0;
        }
        else if(palette == 6)
        {
            spark_r = 1.0;
            spark_g = 0.0;
            spark_b = 0.85;
        }
        else
        {
            spark_r = 1.0;
            spark_g = 1.0;
            spark_b = 1.0;
        }

        spark = wheelspin_SparkBox(ox, oy, w, h, spark_r, spark_g, spark_b);
        spark fadeOverTime(0.05);
        spark.alpha = 1.0;
        wait 0.05;
        spark fadeOverTime(0.28);
        spark.alpha = 0;
        self thread wheelspin_KillSparkDelayed(spark, 0.35);
    }

    self wheelspin_SparkTrimPool();
}

// Colorful pixels on sort 3900 — below wheel text (4000+), above timers (2000+) so no flicker
wheelspin_SparkBurst(duration)
{
    self endon("disconnect");
    self endon("wheelspin_sparks_stop");

    if(!isDefined(duration) || duration <= 0)
        duration = 4;

    end_time = getTime() + (duration * 1000);

    while(getTime() < end_time)
    {
        self wheelspin_Sparks();
        wait 0.25;
    }
}

wheelspin_PlayRevealFx()
{
    self playLocalSound("evt_electrical_surge");

    if(isDefined(level._effect["powerup_grabbed"]))
        playfxontag(level._effect["powerup_grabbed"], self, "tag_eye");

    if(isDefined(level._effect["electric_arc"]))
        playfxontag(level._effect["electric_arc"], self, "tag_eye");
}

createEventSpinWheel(options)
{
    self endon("disconnect");
    self endon("death");

    self notify("wheelspin_sparks_stop");
    self wheelspin_KillSparkOverlays();
    self thread wheelspin_SparkBurst(5.5);
    
    wheel_sort = 4000;
    indicator_sort = 4001;

    if(isDefined(level.wheelspin_sort_wheel))
        wheel_sort = level.wheelspin_sort_wheel;
    if(isDefined(level.wheelspin_sort_indicator))
        indicator_sort = level.wheelspin_sort_indicator;

    wheel_hud = newClientHudElem(self);
    wheel_hud.alignX = "center";
    wheel_hud.alignY = "middle";
    wheel_hud.horzAlign = "center";
    wheel_hud.vertAlign = "middle";
    wheel_hud.x = 0;
    wheel_hud.y = 0;
    wheel_hud.fontScale = 2.2;

    if(isDefined(level.wheelspin_wheel_scale))
        wheel_hud.fontScale = level.wheelspin_wheel_scale;

    wheel_hud.color = (1, 1, 1);
    wheel_hud.alpha = 1;
    wheel_hud.sort = wheel_sort;
    wheel_hud.foreground = true;
    wheel_hud.archived = 0;
    wheel_hud.hidewheninmenu = true;
    
    indicator_hud = newClientHudElem(self);
    indicator_hud.alignX = "center";
    indicator_hud.alignY = "middle";
    indicator_hud.horzAlign = "center";
    indicator_hud.vertAlign = "middle";
    indicator_hud.x = 0;
    indicator_hud.y = -34;
    indicator_hud.fontScale = 1.3;

    if(isDefined(level.wheelspin_indicator_y))
        indicator_hud.y = level.wheelspin_indicator_y;
    if(isDefined(level.wheelspin_indicator_scale))
        indicator_hud.fontScale = level.wheelspin_indicator_scale;

    indicator_hud.color = (1, 0, 0);
    indicator_hud.alpha = 1;
    indicator_hud.sort = indicator_sort;
    indicator_hud.foreground = true;
    indicator_hud.archived = 0;
    indicator_hud.hidewheninmenu = true;
    indicator_hud setText(">>> SPINNING <<<");
    
    fast_iterations = 40;
    self thread playSpinningSound(2.0);
    
    for(i = 0; i < fast_iterations; i++)
    {
        current_option = options[i % options.size];
        wheel_hud setText(current_option);
        wait 0.05;
    }
    
    indicator_hud setText(">>> SLOWING <<<");
    indicator_hud.color = (1, 1, 0);
    
    slow_iterations = 8;
    self thread playSlowSpinSound(2.0);
    
    for(i = 0; i < slow_iterations; i++)
    {
        current_option = options[i % options.size];
        wheel_hud setText(current_option);
        wait 0.25;
    }
    
    final_selection = randomint(options.size);
    final_option = options[final_selection];
    is_good = self isWheelspinGoodEvent(final_option);
    
    wheel_hud setText(final_option);
    wheel_hud.fontScale = 2.65;

    if(isDefined(level.wheelspin_wheel_scale_final))
        wheel_hud.fontScale = level.wheelspin_wheel_scale_final;
    
    if(is_good)
    {
        wheel_hud.color = (0, 1, 0);
        indicator_hud setText(">>> REWARD <<<");
        indicator_hud.color = (1, 1, 0);
        self iprintln("^2" + final_option);
    }
    else
    {
        wheel_hud.color = (1, 0, 0);
        indicator_hud setText(">>> PENALTY <<<");
        indicator_hud.color = (1, 0, 0);
        self iprintln("^1" + final_option);
    }
    
    self playLocalSound("zmb_cha_ching");
    self wheelspin_PlayRevealFx();

    wait 3.0;
    
    self notify("wheelspin_sparks_stop");
    self wheelspin_KillSparkOverlays();

    if(isDefined(wheel_hud))
        wheel_hud destroy();
    if(isDefined(indicator_hud))
        indicator_hud destroy();
    
    self thread executeConcurrentEvent(final_option);
}

executeConcurrentEvent(event_name)
{
    self addWheelspinActiveEvent(event_name, self getWheelspinEventDuration(event_name));
    
    switch(event_name)
    {
        case "One Hit Mode":
            self thread oneHitHealMode();
            break;
        case "Drunk Mode":
            self thread drunkMode();
            break;
        case "Hyperactive Mode":
            self thread hyperactiveMode();
            break;
        case "Red Light Green Light":
            self thread redLightGreenLight();
            break;
        case "Strobe Light":
            self thread strobeLight();
            break;
        case "FPS Lag":
            self thread fpsLag();
            break;
        case "Slow Motion (15s)":
            self thread slowMotion();
            break;
        case "Weapon Jam":
            self thread weaponJam();
            break;
        case "Weapon Roulette":
            self thread weaponRoulette();
            break;
        case "Infinite Recoil":
            self thread infiniteRecoil();
            break;
        case "Earthquake":
            self thread earthquake();
            break;
        case "Lightning Storm":
            self thread lightningStorm();
            break;
        case "4x Points (30s)":
            self thread quadPoints();
            break;
        case "All Perks + 10k Points":
            self thread allPerksAndPoints();
            break;
        case "No Target (30s)":
            self thread noTarget();
            break;
        case "God Mode (30s)":
            self thread godMode();
            break;
        case "Speed Boost (45s)":
            self thread speedBoost();
            break;
        case "Infinite Ammo (60s)":
            self thread infiniteAmmo();
            break;
        case "Random Points (1k-100k)":
            self thread randomPoints();
            break;
        case "Weapon Upgrade":
            self thread weaponUpgrade();
            break;
        case "Powerup Bonanza":
            self thread powerupBonanza();
            break;
    }
}

stopAllEvents()
{
    self notify("stop_all_events");
    self wheelspinCleanupLegacyEventHUD();
    
    // Reset all event flags
    self.one_hit_active = false;
    self.drunk_active = false;
    self.hyperactive_active = false;
    self.red_light_active = false;
    self.strobe_active = false;
    self.fps_lag_active = false;
    self.weapon_jam_active = false;
    roulette_was_active = self.weapon_roulette_active || isDefined(self.original_weapons);
    self.weapon_roulette_active = false;
    self.bo2_weapon_event_block_pap = false;
    self.infinite_recoil_active = false;
    self.earthquake_active = false;
    self.lightning_storm_active = false;
    self.slowgame_active = false;

    if(isDefined(level.bo2_fpslag_forceRestore))
        [[level.bo2_fpslag_forceRestore]]();

    if(isDefined(level.bo2_slowgame_forceCleanup))
        [[level.bo2_slowgame_forceCleanup]](self);

    if(roulette_was_active)
        self restoreOriginalWeapons();
    
    // Reset player stats only if no other speed effects are running
    if(!self.speed_boost_active && !self.hyperactive_active)
        self setMoveSpeedScale(1.0);
    
    // Reset camera angles to normal
    angles = self getPlayerAngles();
    normal_angles = (angles[0], angles[1], 0);
    self setPlayerAngles(normal_angles);
    
}

weaponRoulette()
{
    self endon("disconnect");
    self endon("stop_all_events");
    
    self.weapon_roulette_active = true;
    self.bo2_weapon_event_block_pap = true;
    self storeOriginalWeapons();
    
    self createEventHUD("Weapon Roulette");
    weapon_pool = self getRouletteWeaponPool();
    
    for(i = 0; i < 12; i++)
    {
        if(!self.weapon_roulette_active || !isAlive(self))
            break;
        
        random_weapon = weapon_pool[randomint(weapon_pool.size)];
        self rouletteGiveWeapon(random_weapon);
        self playLocalSound("zmb_powerup_grabbed");
        wait 10;
    }
    
    self.weapon_roulette_active = false;
    self restoreOriginalWeapons();
    self.bo2_weapon_event_block_pap = false;
    
    self endWheelspinEvent("Weapon Roulette");
}

isRouletteKeepWeapon(weapon)
{
    if(!isDefined(weapon) || weapon == "none")
        return true;
    
    if(weapon == "knife_zm" || weapon == "bowie_knife_zm" || weapon == "tazer_knuckles_zm")
        return true;
    
    if(isSubStr(weapon, "equip_") || isSubStr(weapon, "cymbal_") || isSubStr(weapon, "claymore_"))
        return true;
    
    return false;
}

getRouletteWeaponPool()
{
    base_pool = [];
    base_pool[0] = "m1911_zm";
    base_pool[1] = "python_zm";
    base_pool[2] = "judge_zm";
    base_pool[3] = "kard_zm";
    base_pool[4] = "fiveseven_zm";
    base_pool[5] = "beretta93r_zm";
    base_pool[6] = "ak74u_zm";
    base_pool[7] = "mp5k_zm";
    base_pool[8] = "qcw05_zm";
    base_pool[9] = "870mcs_zm";
    base_pool[10] = "rottweil72_zm";
    base_pool[11] = "saiga12_zm";
    base_pool[12] = "srm1216_zm";
    base_pool[13] = "m14_zm";
    base_pool[14] = "saritch_zm";
    base_pool[15] = "m16_zm";
    base_pool[16] = "type95_zm";
    base_pool[17] = "tar21_zm";
    base_pool[18] = "galil_zm";
    base_pool[19] = "fnfal_zm";
    base_pool[20] = "dsr50_zm";
    base_pool[21] = "barrett_zm";
    base_pool[22] = "rpd_zm";
    base_pool[23] = "hamr_zm";
    
    valid_pool = [];
    
    for(i = 0; i < base_pool.size; i++)
    {
        weapon = base_pool[i];
        
        if(isDefined(level.zombie_weapons) && isDefined(level.zombie_weapons[weapon]))
            valid_pool[valid_pool.size] = weapon;
    }
    
    if(valid_pool.size == 0)
        valid_pool[0] = "m1911_zm";
    
    return valid_pool;
}

storeOriginalWeapons()
{
    self.original_weapons = [];
    self.original_clip_ammo = [];
    self.original_stock_ammo = [];
    
    weapons = self getweaponslist();
    
    for(i = 0; i < weapons.size; i++)
    {
        weapon = weapons[i];
        
        if(self isRouletteKeepWeapon(weapon))
            continue;
        
        self.original_weapons[self.original_weapons.size] = weapon;
        self.original_clip_ammo[weapon] = self getweaponammoclip(weapon);
        self.original_stock_ammo[weapon] = self getweaponammostock(weapon);
    }
    
    self.original_current_weapon = self getcurrentweapon();
}

rouletteGiveWeapon(weapon)
{
    if(!isDefined(weapon))
        return;
    
    if(isDefined(level.zombie_weapons) && !isDefined(level.zombie_weapons[weapon]))
        return;
    
    clip = weaponclipsize(weapon);
    stock = weaponmaxammo(weapon);
    current = self getcurrentweapon();
    
    if(!self isRouletteKeepWeapon(current))
        self takeweapon(current);
    
    self giveweapon(weapon);
    
    if(clip > 0)
        self setweaponammoclip(weapon, clip);
    if(stock > 0)
        self setweaponammostock(weapon, stock);
    
    self switchtoweapon(weapon);
}

restoreOriginalWeapons()
{
    if(!isDefined(self.original_weapons))
        return;
    
    current_weapons = self getweaponslist();
    
    for(i = 0; i < current_weapons.size; i++)
    {
        weapon = current_weapons[i];
        
        if(!self isRouletteKeepWeapon(weapon))
            self takeweapon(weapon);
    }
    
    for(i = 0; i < self.original_weapons.size; i++)
    {
        weapon = self.original_weapons[i];
        self giveweapon(weapon);
        
        if(isDefined(self.original_clip_ammo[weapon]))
            self setweaponammoclip(weapon, self.original_clip_ammo[weapon]);
        if(isDefined(self.original_stock_ammo[weapon]))
            self setweaponammostock(weapon, self.original_stock_ammo[weapon]);
    }
    
    if(isDefined(self.original_current_weapon) && self.original_current_weapon != "none" && !self isRouletteKeepWeapon(self.original_current_weapon))
        self switchtoweapon(self.original_current_weapon);
    
    self.original_weapons = undefined;
    self.original_clip_ammo = undefined;
    self.original_stock_ammo = undefined;
    self.original_current_weapon = undefined;
    
    self playLocalSound("zmb_cha_ching");
}

infiniteRecoil()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    self.infinite_recoil_active = true;
    
    // Create HUD
    self createEventHUD("Infinite Recoil");
    
    // Monitor weapon firing for recoil
    self thread monitorInfiniteRecoil();
    
    // Duration: 40 seconds
    wait 40;
    
    self.infinite_recoil_active = false;
    
    self endWheelspinEvent("Infinite Recoil");
}

monitorInfiniteRecoil()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    while(self.infinite_recoil_active)
    {
        self waittill("weapon_fired");
        
        if(self.infinite_recoil_active)
        {
            // Apply massive recoil by adjusting view angles
            angles = self getPlayerAngles();
            recoil_pitch = randomfloatrange(-15, -5); // Upward recoil
            recoil_yaw = randomfloatrange(-10, 10);   // Side to side
            
            new_angles = (angles[0] + recoil_pitch, angles[1] + recoil_yaw, angles[2]);
            self setPlayerAngles(new_angles);
        }
    }
}

redLightGreenLight()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    self.red_light_active = true;
    self.current_light = "GREEN";
    self.last_position = self.origin;
    
    // Create main HUD
    self createEventHUD("Red Light Green Light");
    
    // Create light status HUD
    self.light_hud = newClientHudElem(self);
    self.light_hud.alignX = "center";
    self.light_hud.alignY = "middle";
    self.light_hud.horzAlign = "center";
    self.light_hud.vertAlign = "middle";
    self.light_hud.x = 0;
    self.light_hud.y = -50;
    self.light_hud.fontScale = 3.0;
    self.light_hud.color = (0, 1, 0);
    self.light_hud.alpha = 1;
    self.light_hud.sort = 1001;
    self.light_hud setText("GREEN LIGHT");
    
    // Start monitoring movement
    self thread monitorRedLightMovement();
    
    // Start the light cycle
    self thread redLightGreenLightCycle();
    
    // Duration: 60 seconds
    wait 60;
    
    self.red_light_active = false;
    
    self endWheelspinEvent("Red Light Green Light");
    
    if(isDefined(self.light_hud))
    {
        self.light_hud destroy();
        self.light_hud = undefined;
    }
}

redLightGreenLightCycle()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    green_time = 8.0;
    red_time = 4.0;
    
    while(self.red_light_active)
    {
        // GREEN LIGHT PHASE
        self.current_light = "GREEN";
        self.light_hud setText("GREEN LIGHT");
        self.light_hud.color = (0, 1, 0);
        self playLocalSound("zmb_powerup_grabbed");
        
        wait green_time;
        
        if(!self.red_light_active) break;
        
        // RED LIGHT PHASE
        self.current_light = "RED";
        self.light_hud setText("RED LIGHT");
        self.light_hud.color = (1, 0, 0);
        self.last_position = self.origin;
        self playLocalSound("weap_ak74u_fire_npc");
        
        wait red_time;
        
        // Make each cycle progressively shorter
        green_time = green_time * 0.8;
        red_time = red_time * 0.9;
        
        if(green_time < 2.0) green_time = 2.0;
        if(red_time < 1.0) red_time = 1.0;
    }
}

monitorRedLightMovement()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    while(self.red_light_active)
    {
        if(self.current_light == "RED")
        {
            current_pos = self.origin;
            distance_moved = distance(current_pos, self.last_position);
            
            if(distance_moved > 50)
            {
                self DoDamage(50, self.origin);
                
                // Visual/audio feedback
                self playLocalSound("zmb_cha_ching");
                self thread flashRedScreen();
                
                self.last_position = current_pos;
            }
        }
        
        wait 0.1;
    }
}

flashRedScreen()
{
    self endon("disconnect");
    self endon("death");
    
    flash_overlay = newClientHudElem(self);
    flash_overlay.x = 0;
    flash_overlay.y = 0;
    flash_overlay.alignX = "left";
    flash_overlay.alignY = "top";
    flash_overlay.horzAlign = "fullscreen";
    flash_overlay.vertAlign = "fullscreen";
    flash_overlay setShader("white", 640, 480);
    flash_overlay.color = (1, 0, 0);
    flash_overlay.alpha = 0.7;
    flash_overlay.sort = 1002;
    
    wait 0.2;
    
    flash_overlay fadeOverTime(0.3);
    flash_overlay.alpha = 0;
    
    wait 0.3;
    
    if(isDefined(flash_overlay))
        flash_overlay destroy();
}

earthquake()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    self.earthquake_active = true;
    
    // Create HUD
    self createEventHUD("Earthquake");
    
    // Duration: 35 seconds
    for(i = 0; i < 700; i++)
    {
        if(!self.earthquake_active) break;
        
        // Apply random sliding force
        if(self isOnGround())
        {
            velocity = self getVelocity();
            slide_force = (randomfloatrange(-100, 100), randomfloatrange(-100, 100), 0);
            self setVelocity(velocity + slide_force);
        }
        
        // Add intense view shake
        angles = self getPlayerAngles();
        shake_pitch = randomfloatrange(-5, 5);
        shake_yaw = randomfloatrange(-5, 5);
        shake_roll = randomfloatrange(-3, 3);
        new_angles = (angles[0] + shake_pitch, angles[1] + shake_yaw, angles[2] + shake_roll);
        self setPlayerAngles(new_angles);
        
        wait 0.05;
    }
    
    self.earthquake_active = false;
    
    // Reset camera angles
    angles = self getPlayerAngles();
    normal_angles = (angles[0], angles[1], 0);
    self setPlayerAngles(normal_angles);
    
    self endWheelspinEvent("Earthquake");
}

drunkMode()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    self.drunk_active = true;
    
    // Create HUD
    self createEventHUD("Drunk Mode");
    
    // Duration: 45 seconds
    for(i = 0; i < 450; i++)
    {
        if(!self.drunk_active) break;
        
        // Random view angle changes
        angles = self getPlayerAngles();
        drunk_pitch = randomfloatrange(-5, 5);
        drunk_yaw = randomfloatrange(-10, 10);
        drunk_roll = randomfloatrange(-15, 15);
        
        new_angles = (angles[0] + drunk_pitch, angles[1] + drunk_yaw, angles[2] + drunk_roll);
        self setPlayerAngles(new_angles);
        
        wait 0.1;
    }
    
    self.drunk_active = false;
    
    // Reset camera angles
    angles = self getPlayerAngles();
    normal_angles = (angles[0], angles[1], 0);
    self setPlayerAngles(normal_angles);
    
    self endWheelspinEvent("Drunk Mode");
}

oneHitHealMode()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    self.one_hit_active = true;
    
    // Create HUD
    self createEventHUD("One Hit Mode");
    
    // Set health to 1
    self.maxhealth = 1;
    self.health = 1;
    
    // Monitor zombie kills for healing
    self thread monitorZombieKills();
    
    // Duration: 60 seconds
    wait 60;
    
    self.one_hit_active = false;
    self.maxhealth = 100;
    self.health = self.maxhealth;
    
    self endWheelspinEvent("One Hit Mode");
}

monitorZombieKills()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    while(self.one_hit_active)
    {
        self waittill("zombie_killed");
        
        if(self.one_hit_active)
        {
            // Heal player on zombie kill
            self.health = self.maxhealth;
            self playLocalSound("zmb_powerup_grabbed");
        }
    }
}

hyperactiveMode()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    self.hyperactive_active = true;
    
    // Create HUD
    self createEventHUD("Hyperactive Mode");
    
    // Increase movement speed to 10x
    self setMoveSpeedScale(10.0);
    
    // Duration: 30 seconds
    wait 30;
    
    self.hyperactive_active = false;
    
    if(self.speed_boost_active)
        self setMoveSpeedScale(3.0);
    else
        self setMoveSpeedScale(1.0);
    
    self endWheelspinEvent("Hyperactive Mode");
}

strobeLight()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    self.strobe_active = true;
    
    // Create HUD
    self createEventHUD("Strobe Light");
    
    // Create strobe overlay
    strobe_overlay = newClientHudElem(self);
    strobe_overlay.x = 0;
    strobe_overlay.y = 0;
    strobe_overlay.alignX = "left";
    strobe_overlay.alignY = "top";
    strobe_overlay.horzAlign = "fullscreen";
    strobe_overlay.vertAlign = "fullscreen";
    strobe_overlay setShader("white", 640, 480);
    strobe_overlay.alpha = 0;
    strobe_overlay.sort = 1000;
    
    // Duration: 50 seconds with 3-second cycles
    cycles = int(50 / 3);
    
    for(i = 0; i < cycles; i++)
    {
        if(!self.strobe_active) break;
        
        wait 2;
        if(!self.strobe_active) break;
        
        strobe_overlay.alpha = 0.9;
        wait 1;
        strobe_overlay.alpha = 0;
    }
    
    self.strobe_active = false;
    
    if(isDefined(strobe_overlay))
        strobe_overlay destroy();
    
    self endWheelspinEvent("Strobe Light");
}

fpsLag()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");

    duration = self getWheelspinEventDuration("FPS Lag");

    if(isDefined(level.bo2_fpslag_activate))
        [[level.bo2_fpslag_activate]](self, duration);

    for(i = 0; i < duration; i++)
    {
        if(!isDefined(level.fps_lag_active) || !level.fps_lag_active)
            break;

        wait 1;
    }

    if(isDefined(level.fps_lag_active) && level.fps_lag_active)
    {
        if(isDefined(level.bo2_fpslag_forceRestore))
            [[level.bo2_fpslag_forceRestore]]();
    }

    self endWheelspinEvent("FPS Lag");
}

slowMotion()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");

    duration = self getWheelspinEventDuration("Slow Motion (15s)");

    if(isDefined(level.bo2_slowgame_activate))
        [[level.bo2_slowgame_activate]](self, duration);

    for(i = 0; i < duration; i++)
    {
        if(!isDefined(self.slowgame_active) || !self.slowgame_active)
            break;

        wait 1;
    }

    if(isDefined(self.slowgame_active) && self.slowgame_active)
    {
        if(isDefined(level.bo2_slowgame_forceCleanup))
            [[level.bo2_slowgame_forceCleanup]](self);
    }

    self endWheelspinEvent("Slow Motion (15s)");
}

weaponJam()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    self.weapon_jam_active = true;
    self.bo2_weapon_event_block_pap = true;
    
    // Create HUD
    self createEventHUD("Weapon Jam");
    
    // Monitor weapon firing
    self thread monitorWeaponJam();
    
    // Duration: 40 seconds
    wait 40;
    
    self.weapon_jam_active = false;
    self.bo2_weapon_event_block_pap = false;
    
    self endWheelspinEvent("Weapon Jam");
}

monitorWeaponJam()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    while(self.weapon_jam_active)
    {
        self waittill("weapon_fired");
        
        if(self.weapon_jam_active)
        {
            // 30% chance weapon jams
            if(randomint(100) < 30)
            {
                self playLocalSound("weap_ak74u_fire_npc");
                
                // Brief pause to simulate jam
                current_weapon = self getcurrentweapon();
                if(current_weapon != "none")
                {
                    self takeweapon(current_weapon);
                    wait 0.5;
                    self giveweapon(current_weapon);
                    self switchtoweapon(current_weapon);
                }
            }
        }
    }
}

lightningStorm()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    self.lightning_storm_active = true;
    
    // Create HUD
    self createEventHUD("Lightning Storm");
    
    // Duration: 20 seconds of gentle lightning
    end_time = getTime() + 20000;
    
    while(getTime() < end_time && self.lightning_storm_active)
    {
        // Strike lightning around player every 1.5 seconds (much less frequent)
        self thread strikeLightning();
        wait 1.5;
    }
    
    self.lightning_storm_active = false;
    
    self endWheelspinEvent("Lightning Storm");
}

strikeLightning()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_events");
    
    if(!self.lightning_storm_active) return;
    
    // Get player position
    player_pos = self.origin;
    
    // Create fewer lightning strikes per wave
    num_strikes = randomintrange(1, 3); // 1-2 lightning strikes per wave (much less)
    
    for(i = 0; i < num_strikes; i++)
    {
        // Random angle around player (360 degrees)
        angle = randomfloat(360);
        
        // Random distance from player (100-400 units - further away)
        distance = randomfloatrange(100, 400);
        
        // Calculate strike position
        offset_x = cos(angle) * distance;
        offset_y = sin(angle) * distance;
        strike_pos = player_pos + (offset_x, offset_y, 0);
        
        // Create lightning strike
        self thread createLightningStrike(strike_pos, player_pos);
        
        wait randomfloatrange(0.2, 0.5); // Longer delay between strikes in same wave
    }
}

createLightningStrike(strike_pos, player_pos)
{
    self endon("disconnect");
    self endon("death");
    
    if(!self.lightning_storm_active) return;
    
    // Create lightning bolt from sky to ground
    sky_pos = strike_pos + (0, 0, 1000);
    
    // Create lightning trail effect
    for(i = 0; i < 5; i++)
    {
        trail_pos = sky_pos + ((strike_pos - sky_pos) * (i / 5));
        playfx(level._effect["lightning_dog_spawn"], trail_pos);
        wait 0.02;
    }
    
    // Main lightning impact at strike position
    playfx(level._effect["lightning_dog_spawn"], strike_pos);
    playfx(level._effect["fire_trail"], strike_pos);
    
    // Play thunder sound
    self playSound("zmb_elec_jib_zombie");
    self playSound("wpn_grenade_explode");
    
    // Check if player is near the strike
    distance_to_player = distance(strike_pos, player_pos);
    
    if(distance_to_player < 80)
    {
        // Direct hit - reduced damage
        damage = 25;
        self DoDamage(damage, strike_pos);
        self playLocalSound("zmb_elec_jib_zombie");
    }
    else if(distance_to_player < 150)
    {
        // Close hit - light damage
        damage = 15;
        self DoDamage(damage, strike_pos);
    }
    else if(distance_to_player < 250)
    {
        // Far hit - very light damage
        damage = 5;
        self DoDamage(damage, strike_pos);
    }
    
    // Create ground scorch effect
    wait 0.1;
    playfx(level._effect["fire_trail"], strike_pos);
}

wheelspinCleanupLegacyEventHUD()
{
    self notify("stop_event_hud_countdown");
    
    if(isDefined(self.good_event_hud))
    {
        self.good_event_hud destroy();
        self.good_event_hud = undefined;
    }
    
    if(isDefined(self.event_hud))
    {
        self.event_hud destroy();
        self.event_hud = undefined;
    }
}

createEventHUD(event_name)
{
    // Timer is only on bottom-left event banners (addWheelspinActiveEvent)
}

createGoodEventHUD(event_name)
{
    self createEventHUD(event_name);
}

stopAllGoodEvents()
{
    self notify("stop_all_good_events");
    self wheelspinCleanupLegacyEventHUD();
    
    god_was_active = self.god_mode_active;
    
    self.quad_points_active = false;
    self.notarget_active = false;
    self.god_mode_active = false;
    self.speed_boost_active = false;
    self.infinite_ammo_active = false;
    self.double_damage_active = false;
    
    self.ignoreme = false;
    
    if(god_was_active)
        self disableInvulnerability();
}

quadPoints()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_good_events");
    
    self.quad_points_active = true;
    starting_score = self.score;
    self thread monitorQuadPoints(starting_score);
    wait 30;
    self.quad_points_active = false;
    
    self endWheelspinEvent("4x Points (30s)");
}

monitorQuadPoints(starting_score)
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_good_events");
    
    last_score = starting_score;
    
    while(self.quad_points_active)
    {
        current_score = self.score;
        
        if(current_score > last_score)
        {
            points_earned = current_score - last_score;
            bonus_points = points_earned * 3;
            self.score += bonus_points;
            last_score = self.score;
        }
        else
            last_score = current_score;
        
        wait 0.05;
    }
}

allPerksAndPoints()
{
    self endon("disconnect");
    self endon("death");
    
    if(isDefined(self.score))
        self.score += 10000;
    
    if(isDefined(level.bo2_giveAllPerks))
        self [[level.bo2_giveAllPerks]]();
    else
        self thread wheelspin_giveAllPerksFallback();
    
    self playLocalSound("zmb_cha_ching");
    self iprintln("^2All Perks + 10,000 Points!");
    wait 3;
    self endWheelspinEvent("All Perks + 10k Points");
}

randomPoints()
{
    self endon("disconnect");
    self endon("death");
    
    points_to_give = randomintrange(1000, 100001);
    
    if(isDefined(self.score))
        self.score += points_to_give;
    
    for(i = 0; i < 3; i++)
    {
        angle = randomfloat(360);
        distance = 60 + randomfloat(80);
        offset_x = cos(angle) * distance;
        offset_y = sin(angle) * distance;
        spawn_pos = self.origin + (offset_x, offset_y, 50);
        
        level thread maps\mp\zombies\_zm_powerups::specific_powerup_drop("double_points", spawn_pos);
        wait 0.4;
    }
    
    self playLocalSound("zmb_cha_ching");
    self iprintln("^2Random Points: +" + points_to_give + " Points!");
    wait 3;
    self endWheelspinEvent("Random Points (1k-100k)");
}

wheelspin_giveAllPerksFallback()
{
    mapname = getDvar("mapname");
    all_perks = [];
    all_perks[all_perks.size] = "specialty_armorvest";
    all_perks[all_perks.size] = "specialty_fastreload";
    all_perks[all_perks.size] = "specialty_rof";
    all_perks[all_perks.size] = "specialty_longersprint";
    
    if(mapname != "zm_motd")
        all_perks[all_perks.size] = "specialty_quickrevive";
    
    if(mapname == "zm_tomb" || mapname == "zm_prison" || mapname == "zm_nuked" || mapname == "zm_highrise" || mapname == "zm_buried")
        all_perks[all_perks.size] = "specialty_additionalprimaryweapon";
    
    if(mapname == "zm_prison")
        all_perks[all_perks.size] = "specialty_finalstand";
    
    if(mapname == "zm_motd")
        all_perks[all_perks.size] = "specialty_grenadepulldeath";
    
    if(mapname == "zm_buried")
        all_perks[all_perks.size] = "specialty_nomotionsensor";
    
    if(mapname == "zm_transit")
        all_perks[all_perks.size] = "specialty_scavenger";
    
    for(i = 0; i < all_perks.size; i++)
    {
        if(!self hasperk(all_perks[i]))
        {
            self maps\mp\zombies\_zm_perks::give_perk(all_perks[i], false);
            wait 0.1;
        }
    }
}

noTarget()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_good_events");
    
    self.notarget_active = true;
    self.ignoreme = true;
    wait 30;
    self.notarget_active = false;
    self.ignoreme = false;
    
    self endWheelspinEvent("No Target (30s)");
}

godMode()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_good_events");
    
    self.god_mode_active = true;
    self enableInvulnerability();
    wait 30;
    self.god_mode_active = false;
    self disableInvulnerability();
    
    self endWheelspinEvent("God Mode (30s)");
}

speedBoost()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_good_events");
    
    self.speed_boost_active = true;
    self setMoveSpeedScale(3.0);
    wait 45;
    self.speed_boost_active = false;
    
    if(self.hyperactive_active)
        self setMoveSpeedScale(10.0);
    else
        self setMoveSpeedScale(1.0);
    
    self endWheelspinEvent("Speed Boost (45s)");
}

infiniteAmmo()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_good_events");
    
    self.infinite_ammo_active = true;
    self thread maintainInfiniteAmmo();
    wait 60;
    self.infinite_ammo_active = false;
    
    self endWheelspinEvent("Infinite Ammo (60s)");
}

maintainInfiniteAmmo()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_all_good_events");
    
    while(self.infinite_ammo_active)
    {
        current_weapon = self getcurrentweapon();
        if(current_weapon != "none" && current_weapon != "knife_zm")
        {
            max_clip = weaponclipsize(current_weapon);
            max_stock = weaponmaxammo(current_weapon);
            
            if(max_clip > 0)
                self setweaponammoclip(current_weapon, max_clip);
            if(max_stock > 0)
                self setweaponammostock(current_weapon, max_stock);
        }
        wait 0.5;
    }
}

weaponUpgrade()
{
    self endon("disconnect");
    self endon("death");
    
    current_weapon = self getcurrentweapon();
    
    if(!isDefined(current_weapon) || current_weapon == "none" || current_weapon == "knife_zm")
    {
        self iprintln("^1Weapon Upgrade: No valid weapon held!");
        self endWheelspinEvent("Weapon Upgrade");
        return;
    }
    
    if(self maps\mp\zombies\_zm_weapons::is_weapon_upgraded(current_weapon))
    {
        self iprintln("^3Weapon Upgrade: Already upgraded! +500 points instead.");
        if(isDefined(self.score))
            self.score += 500;
        self endWheelspinEvent("Weapon Upgrade");
        return;
    }
    
    if(!isDefined(level.zombie_weapons[current_weapon]) || !isDefined(level.zombie_weapons[current_weapon].upgrade_name))
    {
        self iprintln("^1Weapon Upgrade: No upgrade available for this weapon!");
        self endWheelspinEvent("Weapon Upgrade");
        return;
    }
    
    upgrade_weapon = level.zombie_weapons[current_weapon].upgrade_name;
    
    self takeweapon(current_weapon);
    self playsound("zmb_perks_packa_upgrade");
    self giveweapon(upgrade_weapon, 0, self maps\mp\zombies\_zm_weapons::get_pack_a_punch_weapon_options(upgrade_weapon));
    self givestartammo(upgrade_weapon);
    self switchtoweapon(upgrade_weapon);
    
    self playLocalSound("zmb_cha_ching");
    self iprintln("^2Weapon Upgrade: Pack-a-Punch!");
    wait 3;
    self endWheelspinEvent("Weapon Upgrade");
}

powerupBonanza()
{
    self endon("disconnect");
    self endon("death");
    
    powerups = [];
    powerups[0] = "double_points";
    powerups[1] = "insta_kill";
    powerups[2] = "full_ammo";
    powerups[3] = "nuke";
    powerups[4] = "carpenter";
    
    for(i = 0; i < 8; i++)
    {
        angle = randomfloat(360);
        distance = 50 + randomfloat(120);
        offset_x = cos(angle) * distance;
        offset_y = sin(angle) * distance;
        spawn_pos = self.origin + (offset_x, offset_y, 50);
        
        random_powerup = powerups[randomint(powerups.size)];
        level thread maps\mp\zombies\_zm_powerups::specific_powerup_drop(random_powerup, spawn_pos);
        wait 0.2;
    }
    
    self playLocalSound("zmb_cha_ching");
    self iprintln("^2Powerup Bonanza!");
    wait 3;
    self endWheelspinEvent("Powerup Bonanza");
}

playSpinningSound(duration)
{
    self endon("disconnect");
    self endon("death");
    
    end_time = getTime() + (duration * 1000);
    
    while(getTime() < end_time)
    {
        self playLocalSound("mouse_click");
        wait 0.15;
    }
}

playSlowSpinSound(duration)
{
    self endon("disconnect");
    self endon("death");
    
    end_time = getTime() + (duration * 1000);
    
    while(getTime() < end_time)
    {
        self playLocalSound("mouse_click");
        wait 0.4;
    }
}