//==============================================================================
// BO2 - Go To Round 5
// Usage: bind F2 "round5" in console / tt.cfg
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
        player thread round5_command();
    }
}

round5_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("round5_notify", "round5");

    for(;;)
    {
        self waittill("round5_notify");

        if(isDefined(level.bo2_viewerSentChat))
            self [[level.bo2_viewerSentChat]]("Round 5");
        else
            self iprintln("^7Viewer sent ^6Round 5");

        if(isDefined(level.bo2_goToRound))
            [[level.bo2_goToRound]](5);
    }
}
