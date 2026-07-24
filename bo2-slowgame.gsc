//==============================================================================
// BO2 - Slow Game Speed (15s)
// Usage: bind F9 "slowgame"  |  wheelspin "Slow Motion (15s)"
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

#define SLOWGAME_DEFAULT_DURATION 15

init()
{
    if(!isDefined(level.cheat_timescale_active))
        level.cheat_timescale_active = false;

    level.bo2_slowgame_activate = ::bo2_slowgame_activate;
    level.bo2_slowgame_forceCleanup = ::bo2_slowgame_forceCleanup;

    level thread onPlayerConnect();
}

bo2_slowgame_activate(player, duration)
{
    if(!isDefined(player))
        return;

    if(!isDefined(duration) || duration < 1)
        duration = SLOWGAME_DEFAULT_DURATION;

    player slowgame_cleanup();
    wait 0.05;
    player thread bo2_slowgame_run(duration);
}

bo2_slowgame_forceCleanup(player)
{
    if(isDefined(player))
        player slowgame_cleanup();
    else
    {
        setDvar("timescale", "1");
        level.cheat_timescale_active = false;
    }
}

onPlayerConnect()
{
    level endon("game_ended");
    for(;;)
    {
        level waittill("connected", player);
        player thread slowgame_command();
        player thread slowgame_death_cleanup();
        player thread slowgame_connectCleanup();
    }
}

slowgame_connectCleanup()
{
    self endon("disconnect");
    wait 2;

    if(isDefined(self.slowgame_active) && self.slowgame_active)
        return;

    if(isDefined(level.cheat_timescale_active) && level.cheat_timescale_active)
        self slowgame_cleanup();
}

slowgame_death_cleanup()
{
    self endon("disconnect");

    for(;;)
    {
        self waittill("death");
        self slowgame_cleanup();
    }
}

slowgame_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("slowgame_notify", "slowgame");

    for(;;)
    {
        self waittill("slowgame_notify");
        [[level.bo2_slowgame_activate]](self, SLOWGAME_DEFAULT_DURATION);
    }
}

bo2_slowgame_run(duration)
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_slowgame");
    self endon("stop_all_events");

    if(isDefined(self.slowgame_active) && self.slowgame_active)
        return;

    session = randomint(999999);
    self.slowgame_session = session;
    self.slowgame_active = true;
    level.cheat_timescale_active = true;

    setDvar("timescale", "0.5");
    self thread slowgame_timescale_enforcer(session);

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Slow Motion");
    else
        self iprintln("^7Viewer sent ^6Slow Motion");

    for(i = 0; i < duration; i++)
    {
        if(!isDefined(self.slowgame_active) || !self.slowgame_active)
            return;

        if(!isDefined(self.slowgame_session) || self.slowgame_session != session)
            return;

        wait 1;
    }

    if(!isDefined(self.slowgame_session) || self.slowgame_session != session)
        return;

    self slowgame_cleanup();

    if(isAlive(self))
        self iprintln("^7Game Speed: NORMAL");

    self notify("bo2_slowgame_finished");
}

slowgame_cleanup()
{
    self.slowgame_active = false;
    self.slowgame_session = undefined;
    self notify("stop_slowgame");

    setDvar("timescale", "1");
    level.cheat_timescale_active = false;

    if(isDefined(level.bo2_endEventBanner))
        self [[level.bo2_endEventBanner]]("Slow Motion");
}

slowgame_timescale_enforcer(session)
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_slowgame");
    self endon("stop_all_events");

    while(isDefined(self.slowgame_active) && self.slowgame_active && isDefined(self.slowgame_session) && self.slowgame_session == session)
    {
        setDvar("timescale", "0.5");
        wait 0.2;
    }
}
