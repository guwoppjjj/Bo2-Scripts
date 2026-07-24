//==============================================================================
// BO2 - Power-Up Rain Command
// Usage: bind key "poweruprain" in console
// Spawns 5-8 random powerups around the player in a medium radius
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

init()
{
    level thread onPlayerConnect();
    
    if(!isDefined(level.powerup_rain_active))
        level.powerup_rain_active = false;
}

onPlayerConnect()
{
    level endon("game_ended");
    for(;;)
    {
        level waittill("connected", player);
        player thread poweruprain_command();
    }
}

poweruprain_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("poweruprain_notify", "poweruprain");
    
    for(;;)
    {
        self waittill("poweruprain_notify");
        self thread spawnPowerupRain();
    }
}

spawnSinglePowerup(powerup_type, spawn_position)
{
    // Use BO2's native powerup spawn system
    if(isDefined(level.zombie_powerup_drop))
    {
        level thread [[ level.zombie_powerup_drop ]](spawn_position, powerup_type);
    }
    else
    {
        // Fallback method using BO2 powerup system
        level thread maps\mp\zombies\_zm_powerups::specific_powerup_drop(powerup_type, spawn_position);
    }
}

spawnPowerupRain()
{
    if(isDefined(level.powerup_rain_active) && level.powerup_rain_active)
    {
        self iprintln("^1Power-Up Rain already active!");
        return;
    }
    
    level.powerup_rain_active = true;
    
    // BO2 Power-up list
    powerups = [];
    powerups[0] = "double_points";
    powerups[1] = "insta_kill";
    powerups[2] = "full_ammo";
    powerups[3] = "nuke";
    powerups[4] = "carpenter";
    
    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Powerup Rain");
    else
        self iprintln("^7Viewer sent ^6Powerup Rain");
    
    // Create timer HUD
    self thread createPowerupRainTimer();
    
    // Spawn powerups every second for 30 seconds
    for(i = 0; i < 30; i++)
    {
        if(!isDefined(level.powerup_rain_active) || !level.powerup_rain_active)
            break;
            
        // Generate random position around player
        angle = randomfloat(360);
        distance = 80 + randomfloat(120); // Between 80-200 units from player
        
        offset_x = cos(angle) * distance;
        offset_y = sin(angle) * distance;
        
        spawn_pos = self.origin + (offset_x, offset_y, 0);
        
        // Find ground position
        ground_trace = bulletTrace(spawn_pos + (0, 0, 100), spawn_pos + (0, 0, -200), false, undefined);
        
        if(isDefined(ground_trace["position"]))
        {
            final_spawn_pos = ground_trace["position"] + (0, 0, 8);
        }
        else
        {
            final_spawn_pos = spawn_pos;
        }
        
        // Select random powerup
        random_index = randomint(powerups.size);
        selected_powerup = powerups[random_index];
        
        // Spawn powerup immediately
        self thread spawnSinglePowerup(selected_powerup, final_spawn_pos);
        
        wait 1.0; // Wait 1 second before next spawn
    }
    
    level.powerup_rain_active = false;
}

createPowerupRainTimer()
{
    self endon("disconnect");
    self endon("death");

    layout = level.bo2_layout;
    timer_slot = 2;
    label_scale = 1.0;
    timer_scale = 1.35;
    label_color = (1, 1, 0);
    timer_color = (0, 1, 0);

    if(isDefined(layout))
    {
        if(isDefined(layout.powerup_rain_timer_slot))
            timer_slot = layout.powerup_rain_timer_slot;
        if(isDefined(layout.powerup_rain_label_scale))
            label_scale = layout.powerup_rain_label_scale;
        if(isDefined(layout.powerup_rain_timer_scale))
            timer_scale = layout.powerup_rain_timer_scale;
        if(isDefined(layout.powerup_rain_label_color))
            label_color = layout.powerup_rain_label_color;
        if(isDefined(layout.powerup_rain_timer_color))
            timer_color = layout.powerup_rain_timer_color;
    }

    timer_hud = newClientHudElem(self);

    if(isDefined(level.bo2_applyRightTimerHudElem))
        [[level.bo2_applyRightTimerHudElem]](timer_hud, timer_slot, 2);
    else
    {
        timer_hud.alignX = "right";
        timer_hud.alignY = "top";
        timer_hud.horzAlign = "user_right";
        timer_hud.vertAlign = "user_top";
        timer_hud.x = -12;
        timer_hud.alpha = 1;
        timer_hud.sort = 2102;
    }

    if(isDefined(level.bo2_rightTimerNumberY))
        timer_hud.y = [[level.bo2_rightTimerNumberY]](timer_slot);
    else
        timer_hud.y = 208;

    timer_hud.fontScale = timer_scale;
    timer_hud.color = timer_color;

    label_hud = newClientHudElem(self);

    if(isDefined(level.bo2_applyRightTimerHudElem))
        [[level.bo2_applyRightTimerHudElem]](label_hud, timer_slot, 2);
    else
    {
        label_hud.alignX = "right";
        label_hud.alignY = "top";
        label_hud.horzAlign = "user_right";
        label_hud.vertAlign = "user_top";
        label_hud.x = -12;
        label_hud.alpha = 1;
        label_hud.sort = 2102;
    }

    if(isDefined(level.bo2_rightTimerLabelY))
        label_hud.y = [[level.bo2_rightTimerLabelY]](timer_slot);
    else
        label_hud.y = 188;

    label_hud.fontScale = label_scale;
    label_hud.color = label_color;
    label_hud setText("Power-Up Rain:");
    
    // Countdown from 30 to 0
    for(i = 30; i > 0; i--)
    {
        if(!isDefined(level.powerup_rain_active) || !level.powerup_rain_active)
            break;
            
        timer_hud setValue(i);
        
        // Change color as time runs out
        if(i <= 10)
            timer_hud.color = (1, 0, 0); // Red for last 10 seconds
        else if(i <= 20)
            timer_hud.color = (1, 1, 0); // Yellow for last 20 seconds
        
        wait 1.0;
    }
    
    // Clean up HUD elements
    if(isDefined(timer_hud))
        timer_hud destroy();
    if(isDefined(label_hud))
        label_hud destroy();
}

getPowerupDisplayName(powerup_type)
{
    switch(powerup_type)
    {
        case "double_points":
            return "Double Points";
        case "insta_kill":
            return "Insta Kill";
        case "full_ammo":
            return "Max Ammo";
        case "nuke":
            return "Nuke";
        case "carpenter":
            return "Carpenter";
        default:
            return "Unknown";
    }
}