//==============================================================================
// BO2 - FPS Lag (30s)
// Usage: bind F11 "fpslag"  |  fpsrestore  |  wheelspin "FPS Lag"
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

#define FPSLAG_DEFAULT_DURATION 30

init()
{
    if(!isDefined(level.fps_lag_active))
        level.fps_lag_active = false;

    level.bo2_fpslag_activate = ::bo2_fpslag_activate;
    level.bo2_fpslag_forceRestore = ::bo2_fpslag_forceRestore;

    level thread onPlayerConnect();
}

bo2_fpslag_activate(player, duration)
{
    if(!isDefined(player))
        return;

    if(!isDefined(duration) || duration < 1)
        duration = FPSLAG_DEFAULT_DURATION;

    player notify("stop_fpslag");
    wait 0.05;
    player thread bo2_fpslag_run(duration);
}

bo2_fpslag_forceRestore()
{
    level notify("fps_restore_now");
    level notify("stop_fpslag");

    if(isDefined(level.original_maxfps))
        setDvar("com_maxfps", level.original_maxfps);
    else
        setDvar("com_maxfps", "125");

    if(isDefined(level.original_vsync))
        setDvar("r_vsync", level.original_vsync);
    else
        setDvar("r_vsync", "0");

    if(isDefined(level.original_fullbright))
        setDvar("r_fullbright", level.original_fullbright);
    else
        setDvar("r_fullbright", "0");

    level.fps_lag_active = false;
}

onPlayerConnect()
{
    level endon("game_ended");
    for(;;)
    {
        level waittill("connected", player);
        player thread fpslag_command();
        player thread fpslag_connectCleanup();
    }
}

fpslag_connectCleanup()
{
    self endon("disconnect");
    wait 2;

    if(isDefined(level.fps_lag_active) && level.fps_lag_active)
        return;

    bo2_fpslag_forceRestore();
}

fpslag_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("fpslag_notify", "fpslag");
    self notifyOnPlayerCommand("fpsrestore_notify", "fpsrestore");

    for(;;)
    {
        self waittill_any("fpslag_notify", "fpsrestore_notify");

        if(isDefined(level.fps_lag_active) && level.fps_lag_active)
            self bo2_fpslag_restorePlayer();
        else
            [[level.bo2_fpslag_activate]](self, FPSLAG_DEFAULT_DURATION);
    }
}

bo2_fpslag_run(duration)
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_fpslag");
    self endon("stop_all_events");
    self endon("fps_restore_now");

    if(isDefined(level.fps_lag_active) && level.fps_lag_active)
    {
        self iprintln("^1FPS lag already active!");
        return;
    }

    level.fps_lag_active = true;

    if(!isDefined(level.original_maxfps))
        level.original_maxfps = getDvar("com_maxfps");
    if(!isDefined(level.original_vsync))
        level.original_vsync = getDvar("r_vsync");
    if(!isDefined(level.original_fullbright))
        level.original_fullbright = getDvar("r_fullbright");

    setDvar("com_maxfps", "12");
    setDvar("r_vsync", "0");
    setDvar("r_fullbright", "100");

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("FPS Lag");
    else
        self iprintln("^7Viewer sent ^6FPS Lag");

    self thread bo2_fpslag_enforcer();

    if(isDefined(level.bo2_waitRealSeconds))
        self [[level.bo2_waitRealSeconds]](duration);
    else
        wait duration;

    self bo2_fpslag_restorePlayer();
    self notify("bo2_fpslag_finished");
}

bo2_fpslag_enforcer()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_fpslag");
    self endon("stop_all_events");
    self endon("fps_restore_now");

    while(isDefined(level.fps_lag_active) && level.fps_lag_active)
    {
        setDvar("com_maxfps", "12");
        setDvar("r_vsync", "0");
        setDvar("r_fullbright", "100");
        wait 0.2;
    }
}

bo2_fpslag_restorePlayer()
{
    self notify("stop_fpslag");

    if(isDefined(level.original_maxfps))
        setDvar("com_maxfps", level.original_maxfps);
    else
        setDvar("com_maxfps", "125");

    if(isDefined(level.original_vsync))
        setDvar("r_vsync", level.original_vsync);
    else
        setDvar("r_vsync", "0");

    if(isDefined(level.original_fullbright))
        setDvar("r_fullbright", level.original_fullbright);
    else
        setDvar("r_fullbright", "0");

    level.fps_lag_active = false;

    if(isDefined(level.bo2_endEventBanner))
        self [[level.bo2_endEventBanner]]("FPS Lag");

    if(isAlive(self))
        self iprintln("^2FPS and Fullbright Restored to Normal!");
}
