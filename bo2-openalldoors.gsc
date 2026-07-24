//==============================================================================
// BO2 - Open All Doors Command
// Usage: In Plutonium console type: bind F5 "opendoors"
//        (Replace F5 with any key you prefer)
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
        player thread opendoors_command();
    }
}

opendoors_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("opendoors_notify", "opendoors");

    for(;;)
    {
        self waittill("opendoors_notify");
        self thread openAllDoors();
    }
}

openAllDoors()
{
    // Unlock all doors via dvar
    setDvar("zombie_unlock_all", 1);

    // Trigger all buyable doors
    doors = getEntArray("zombie_door", "targetname");
    for(i = 0; i < doors.size; i++)
    {
        if(isDefined(doors[i]))
        {
            doors[i] notify("trigger", self);
            wait 0.05;
        }
    }

    // Trigger all debris/blockages
    debris = getEntArray("zombie_debris", "targetname");
    for(i = 0; i < debris.size; i++)
    {
        if(isDefined(debris[i]))
        {
            debris[i] notify("trigger", self);
            wait 0.05;
        }
    }

    self playLocalSound("zmb_powerup_grabbed");
    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Open All Doors");
    else
        self iprintln("^7Viewer sent ^6Open All Doors");
}
