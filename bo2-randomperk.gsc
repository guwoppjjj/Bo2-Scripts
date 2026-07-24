//==============================================================================
// BO2 - Random Perk Give / Take
// Usage: bind J "randomperk" | bind . "takerandomperk"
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
        player thread randomperk_listener();
        player thread takerandomperk_listener();
    }
}

randomperk_listener()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("randomperk_notify", "randomperk");

    for(;;)
    {
        self waittill("randomperk_notify");

        if(isDefined(level.bo2_giveRandomPerk))
            self thread [[level.bo2_giveRandomPerk]]();
        else
            self iprintln("^1Perk mod not loaded — need bo2-perks script!");
    }
}

takerandomperk_listener()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("takerandomperk_notify", "takerandomperk");

    for(;;)
    {
        self waittill("takerandomperk_notify");

        if(isDefined(level.bo2_takeRandomPerk))
            self thread [[level.bo2_takeRandomPerk]]();
        else
            self iprintln("^1Perk mod not loaded — need bo2-perks script!");
    }
}
