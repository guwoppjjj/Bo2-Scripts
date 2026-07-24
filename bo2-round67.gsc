//==============================================================================
// BO2 - Go To Round 67
// Usage: bind F6 "round67" in console / tt.cfg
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
        player thread round67_command();
    }
}

round67_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("round67_notify", "round67");

    for(;;)
    {
        self waittill("round67_notify");

        if(isDefined(level.bo2_viewerSentChat))
            self [[level.bo2_viewerSentChat]]("Round 67");
        else
            self iprintln("^7Viewer sent ^6Round 67");

        if(isDefined(level.bo2_goToRound))
            [[level.bo2_goToRound]](67);
    }
}
