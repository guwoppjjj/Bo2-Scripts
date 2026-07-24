//==============================================================================
// BO2 - Skip Round Command
// Usage: bind key "skipround" in console
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

init()
{
    level.skip_count = 0;
    level.skip_timer_running = false;
    
    level thread onPlayerConnect();
}

onPlayerConnect()
{
    level endon("game_ended");
    for(;;)
    {
        level waittill("connected", player);
        player thread skipround_command();
    }
}

skipround_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("skipround_notify", "skipround");
    
    for(;;)
    {
        self waittill("skipround_notify");
        self thread addSkipToCounter();
    }
}

addSkipToCounter()
{
    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Skip Round");
    else
        self iprintln("^7Viewer sent ^6Skip Round");

    level.skip_count++;
    
    if(!level.skip_timer_running)
    {
        level.skip_timer_running = true;
        level thread processSkipTimer();
    }
}

processSkipTimer()
{
    level endon("game_ended");
    
    while(level.skip_count > 0)
    {
        level thread executeSkipRound();
        level.skip_count--;
        
        if(level.skip_count > 0)
        {
            wait 3.5;
        }
    }
    
    level.skip_timer_running = false;
}

executeSkipRound()
{
    if(!isDefined(level.zombie_total) || !isDefined(level.round_number))
    {
        return;
    }
    
    // Speed up game to 10x for 10.6 seconds real time
    setDvar("timescale", "10");
    
    // Kill all zombies rapidly during speed-up
    end_time = getTime() + 10600; // 10.6 seconds real time = 106 seconds game time at 10x
    
    while(getTime() < end_time)
    {
        zombies = getaiarray("axis");
        for(i = 0; i < zombies.size; i++)
        {
            if(isDefined(zombies[i]) && isAlive(zombies[i]))
            {
                zombies[i] DoDamage(zombies[i].health + 1000, zombies[i].origin);
            }
        }
        
        level.zombie_total = 0;
        wait 0.05;
    }
    
    // Reset to normal speed
    setDvar("timescale", "1");
}