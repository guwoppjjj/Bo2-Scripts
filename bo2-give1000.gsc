//==============================================================================
// BO2 - Give 1000 Points
// Usage: bind F3 "give1000" in console / tt.cfg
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
        player thread give1000_command();
    }
}

give1000_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("give1000_notify", "give1000");

    for(;;)
    {
        self waittill("give1000_notify");
        self thread do_give1000();
    }
}

do_give1000()
{
    self endon("disconnect");

    // Use the game score system (updates HUD + pers score) — manual score += with add(0) often did nothing visible
    self maps\mp\zombies\_zm_score::add_to_player_score(1000);

    self playLocalSound("zmb_cha_ching");

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("1,000 Points");
    else
        self iprintln("^7Viewer sent ^61,000 Points");
}
