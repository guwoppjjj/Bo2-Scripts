//==============================================================================
// BO2 - Random Powerup Drop
// Usage: bind X "randompowerup" in console / tt.cfg
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

init()
{
    level thread onPlayerConnect();
}

onPlayerConnect()
{
    level endon("game_ended");
    for(;;)
    {
        level waittill("connected", player);
        player thread randompowerup_command();
    }
}

randompowerup_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("randompowerup_notify", "randompowerup");

    for(;;)
    {
        self waittill("randompowerup_notify");
        self thread do_randompowerup();
    }
}

getRandomPowerupPool()
{
    powerups = [];
    powerups[powerups.size] = "double_points";
    powerups[powerups.size] = "insta_kill";
    powerups[powerups.size] = "full_ammo";
    powerups[powerups.size] = "nuke";
    powerups[powerups.size] = "carpenter";
    return powerups;
}

getRandomPowerupLabel(powerup_type)
{
    switch(powerup_type)
    {
        case "double_points":
            return "Double Points";
        case "insta_kill":
            return "Insta-Kill";
        case "full_ammo":
            return "Max Ammo";
        case "nuke":
            return "Nuke";
        case "carpenter":
            return "Carpenter";
        default:
            return powerup_type;
    }
}

spawnRandomPowerupDrop(powerup_type, spawn_position)
{
    if(isDefined(level.zombie_powerup_drop))
        level thread [[level.zombie_powerup_drop]](spawn_position, powerup_type);
    else
        level thread maps\mp\zombies\_zm_powerups::specific_powerup_drop(powerup_type, spawn_position);
}

do_randompowerup()
{
    powerups = getRandomPowerupPool();
    powerup_type = powerups[randomint(powerups.size)];
    label = getRandomPowerupLabel(powerup_type);

    forward = anglestoforward(self.angles);
    spawn_pos = self.origin + (forward * 90);
    ground_trace = bulletTrace(spawn_pos + (0, 0, 100), spawn_pos + (0, 0, -200), false, undefined);

    if(isDefined(ground_trace["position"]))
        spawn_pos = ground_trace["position"] + (0, 0, 8);

    self thread spawnRandomPowerupDrop(powerup_type, spawn_pos);

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Random Powerup: " + label);
    else
        self iprintln("^7Viewer sent ^6Random Powerup: ^2" + label);
}
