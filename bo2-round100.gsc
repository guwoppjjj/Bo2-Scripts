//==============================================================================
// BO2 - Go To Round 100
// Usage: bind 9 "round100" in console / tt.cfg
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
        player thread round100_command();
    }
}

round100_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("round100_notify", "round100");

    for(;;)
    {
        self waittill("round100_notify");

        if(isDefined(level.bo2_viewerSentChat))
            self [[level.bo2_viewerSentChat]]("Round 100");
        else
            self iprintln("^7Viewer sent ^6Round 100");

        if(isDefined(level.bo2_goToRound))
            [[level.bo2_goToRound]](100);
    }
}
