//==============================================================================
// BO2 - Instant Ray Gun
// Usage: bind P "raygun"  |  exec tt.cfg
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
        player thread raygun_command();
    }
}

raygun_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("raygun_notify", "raygun");

    for(;;)
    {
        self waittill("raygun_notify");
        self thread giveRayGun();
    }
}

giveRayGun()
{
    weapon = "ray_gun_zm";

    if(isDefined(level.zombie_weapons) && !isDefined(level.zombie_weapons[weapon]))
    {
        self iprintln("^1Ray Gun not available on this map!");
        return;
    }

    current = self getcurrentweapon();

    if(isDefined(current) && current != "none" && current != "knife_zm")
    {
        if(!isSubStr(current, "knife") && !isSubStr(current, "bowie"))
            self takeweapon(current);
    }

    self giveweapon(weapon);
    self givemaxammo(weapon);
    self switchtoweapon(weapon);
    self playlocalsound("zmb_powerup_grabbed");

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Ray Gun");
    else
        self iprintln("^7Viewer sent ^2Ray Gun");
}
