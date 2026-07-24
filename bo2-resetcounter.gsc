//==============================================================================
// BO2 - Reset Counter Command
// Usage: bind key "resetcounter" in console
// Gives 1 minute of zombie immunity with countdown timer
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
        player thread resetcounter_command();
    }
}

resetcounter_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("resetcounter_notify", "resetcounter");
    
    for(;;)
    {
        self waittill("resetcounter_notify");
        self thread executeResetCounter();
    }
}

executeResetCounter()
{
    // Check if reset is already active
    if(isDefined(self.reset_active) && self.reset_active)
    {
        self iprintln("^1Reset Counter already active!");
        return;
    }
    
    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Reset Counter");
    else
        self iprintln("^7Viewer sent ^6Reset Counter");
    self thread resetCounterCountdown();
}

resetCounterCountdown()
{
    self endon("disconnect");
    self endon("death");
    
    // Set reset active flag
    self.reset_active = true;
    
    // Enable notarget (zombies ignore player)
    self.ignoreme = true;
    
    // Create countdown HUD
    counter_hud = newClientHudElem(self);
    counter_hud.alignX = "center";
    counter_hud.alignY = "middle";
    counter_hud.horzAlign = "center";
    counter_hud.vertAlign = "middle";
    counter_hud.x = 0;
    counter_hud.y = -80;
    counter_hud.fontScale = 3.0;
    counter_hud.color = (0, 1, 0); // Green color
    counter_hud.alpha = 1;
    counter_hud.sort = 1000;
    
    // Create "RESET COUNTER" label
    label_hud = newClientHudElem(self);
    label_hud.alignX = "center";
    label_hud.alignY = "middle";
    label_hud.horzAlign = "center";
    label_hud.vertAlign = "middle";
    label_hud.x = 0;
    label_hud.y = -120;
    label_hud.fontScale = 2.0;
    label_hud.color = (1, 1, 0); // Yellow color
    label_hud.alpha = 1;
    label_hud.sort = 1000;
    label_hud setText("RESET COUNTER");
    
    // Create "GALAXY = SAVE" label
    galaxy_hud = newClientHudElem(self);
    galaxy_hud.alignX = "center";
    galaxy_hud.alignY = "middle";
    galaxy_hud.horzAlign = "center";
    galaxy_hud.vertAlign = "middle";
    galaxy_hud.x = 0;
    galaxy_hud.y = -40;
    galaxy_hud.fontScale = 1.5;
    galaxy_hud.color = (0, 1, 1); // Cyan color
    galaxy_hud.alpha = 1;
    galaxy_hud.sort = 1000;
    galaxy_hud setText("GALAXY = SAVE");
    
    // 60 second countdown (1 minute)
    for(i = 60; i > 0; i--)
    {
        counter_hud setText("" + i);
        
        // Change color as time runs out
        if(i <= 10)
            counter_hud.color = (1, 0, 0); // Red for last 10 seconds
        else if(i <= 30)
            counter_hud.color = (1, 1, 0); // Yellow for last 30 seconds
        
        wait 1.0;
    }
    
    // Disable notarget (zombies can target player again)
    self.ignoreme = false;
    
    // Show "TIME'S UP" message
    counter_hud setText("0");
    counter_hud.color = (1, 0, 0); // Red
    label_hud setText("TIME'S UP!");
    label_hud.color = (1, 0, 0); // Red
    galaxy_hud setText("RESET OVER");
    galaxy_hud.color = (1, 0, 0); // Red
    
    wait 2.0;
    
    // Fade out and clean up
    counter_hud fadeOverTime(1.0);
    counter_hud.alpha = 0;
    label_hud fadeOverTime(1.0);
    label_hud.alpha = 0;
    galaxy_hud fadeOverTime(1.0);
    galaxy_hud.alpha = 0;
    
    wait 1.0;
    
    if(isDefined(counter_hud))
        counter_hud destroy();
    if(isDefined(label_hud))
        label_hud destroy();
    if(isDefined(galaxy_hud))
        galaxy_hud destroy();
    
    // Clear reset active flag
    self.reset_active = false;
    
    self iprintln("^1Reset Counter ended - Zombies are back!");
}