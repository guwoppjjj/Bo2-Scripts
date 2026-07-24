//==============================================================================
// BO2 - Go To Round 255
// Usage: bind F1 "round255" in console / tt.cfg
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
        player thread round255_command();
    }
}

round255_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("round255_notify", "round255");

    for(;;)
    {
        self waittill("round255_notify");

        if(isDefined(level.bo2_viewerSentChat))
            self [[level.bo2_viewerSentChat]]("Round 255");
        else
            self iprintln("^7Viewer sent ^6Round 255");

        if(isDefined(level.bo2_goToRound))
            [[level.bo2_goToRound]](255);
    }
}
