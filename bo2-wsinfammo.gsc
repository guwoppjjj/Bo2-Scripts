//==============================================================================
// BO2 - Infinite Ammo (30s)
// Usage: bind F4 "wsinfammo"  |  exec tt.cfg
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

// Duration: 60 seconds (original wheel)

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
        player thread wsinfammo_command();
    }
}

wsinfammo_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("wsinfammo_notify", "wsinfammo");

    for(;;)
    {
        self waittill("wsinfammo_notify");
        if(isDefined(level.bo2_viewerSentChat))
            self [[level.bo2_viewerSentChat]]("Infinite Ammo");
        else
            self iprintln("^7Viewer sent ^2Infinite Ammo");
        self notify("stop_wsinfammo");
        wait 0.05;
        self thread wsinfammo_run();
    }
}

wsinfammo_run()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_wsinfammo");

    self.infinite_ammo_active = true;

    if(isDefined(level.bo2_addEventBanner))
        self [[level.bo2_addEventBanner]]("Infinite Ammo", "Infinite Ammo", 60, true);

    self thread wsinfammo_maintain();

    if(isDefined(level.bo2_waitRealSeconds))
        self [[level.bo2_waitRealSeconds]](60);
    else
        wait 60;

    self notify("stop_wsinfammo");
    self.infinite_ammo_active = false;

    if(isDefined(level.bo2_endEventBanner))
        self [[level.bo2_endEventBanner]]("Infinite Ammo");
}

wsinfammo_maintain()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_wsinfammo");

    while(self.infinite_ammo_active)
    {
        current_weapon = self getcurrentweapon();

        if(isDefined(current_weapon) && current_weapon != "none" && current_weapon != "knife_zm")
        {
            if(!isSubStr(current_weapon, "knife") && !isSubStr(current_weapon, "bowie"))
                self givemaxammo(current_weapon);
        }
        wait 0.5;
    }
}
