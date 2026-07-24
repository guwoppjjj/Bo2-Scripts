//==============================================================================
// BO2 - Instant Down Command
// Usage: In Plutonium console type: bind F7 "instantdown"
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
        player thread instantdown_command();
    }
}

instantdown_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("instantdown_notify", "instantdown");

    for(;;)
    {
        self waittill("instantdown_notify");
        self thread executeInstantDown();
    }
}

executeInstantDown()
{
    // Only down if player is alive and not already downed
    if(!isAlive(self))
        return;

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Instant Down");
    else
        self iprintln("^7Viewer sent ^6Instant Down");

    // Strip health first so damage always triggers a down
    self.maxhealth = 1;
    self.health = 1;

    // Now deal damage to trigger the proper down sequence
    self DoDamage(999, self.origin);
}
