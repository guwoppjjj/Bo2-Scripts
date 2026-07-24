//==============================================================================

// BO2 - Remove All Points

// Usage: bind - "takeallpoints"  |  exec tt.cfg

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

        player thread takeallpoints_command();

    }

}



takeallpoints_command()

{

    self endon("disconnect");

    level endon("game_ended");

    self notifyOnPlayerCommand("takeallpoints_notify", "takeallpoints");



    for(;;)

    {

        self waittill("takeallpoints_notify");

        self thread do_takeallpoints();

    }

}



do_takeallpoints()

{

    self endon("disconnect");



    if(!isDefined(self.score))

    {

        self iprintln("^1Error: Points not available!");

        return;

    }



    if(self.score <= 0)

    {

        self iprintln("^3You already have ^20 ^3points!");

        return;

    }



    points_removed = self.score;



    // Official ZM score removal (updates bank + stats)

    self maps\mp\zombies\_zm_score::minus_to_player_score(points_removed);



    // Force zero in case HUD/bank lags behind minus_to_player_score

    self.score = 0;



    if(isDefined(self.pers) && isDefined(self.pers["score"]))

        self.pers["score"] = 0;



    // Drain any leftover (PaP bank display quirks on some maps)

    if(self.score > 0)

        self maps\mp\zombies\_zm_score::minus_to_player_score(self.score);



    self.score = 0;



    self playLocalSound("zmb_cha_ching");



    if(isDefined(level.bo2_viewerSentChat))

        self [[level.bo2_viewerSentChat]]("Remove Points");

    else

        self iprintln("^7Viewer removed ^6" + points_removed + " Points");

}


