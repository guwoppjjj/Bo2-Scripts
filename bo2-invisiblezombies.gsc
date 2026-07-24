//==============================================================================
// BO2 - Invisible Zombies (25 seconds)
// Usage: bind [ "invisiblezombies"  |  exec tt.cfg
// Hides all zombies — new spawns stay hidden until timer ends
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
        player thread invisiblezombies_command();
    }
}

invisiblezombies_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("invisiblezombies_notify", "invisiblezombies");
    
    for(;;)
    {
        self waittill("invisiblezombies_notify");
        self thread executeInvisibleZombies();
    }
}

executeInvisibleZombies()
{
    if(isDefined(level.invisible_zombies_active) && level.invisible_zombies_active)
    {
        self iprintln("^1Invisible zombies already active!");
        return;
    }
    
    level.invisible_zombies_active = true;
    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Invisible Zombies");
    else
        self iprintln("^7Viewer sent ^6Invisible Zombies");
    if(isDefined(level.bo2_notifyHudLayoutChanged))
        [[level.bo2_notifyHudLayoutChanged]]();
    
    self thread invisibleZombiesTimerHUD();
    level thread invisibleZombiesHideLoop();
    
    wait 25;
    
    level.invisible_zombies_active = false;
    level notify("invisible_zombies_end");
    
    self stopInvisibleZombiesHUD();
    
    if(isDefined(level.bo2_notifyHudLayoutChanged))
        [[level.bo2_notifyHudLayoutChanged]]();
    
    zombies = getaiarray("axis");
    for(i = 0; i < zombies.size; i++)
    {
        if(isDefined(zombies[i]))
            zombies[i] show();
    }
    
    self iprintln("^3Zombies visible again!");
}

destroyInvisibleZombiesHUDElems()
{
    if(isDefined(self.invisible_zombies_timer_hud))
    {
        self.invisible_zombies_timer_hud destroy();
        self.invisible_zombies_timer_hud = undefined;
    }
    
    if(isDefined(self.invisible_zombies_label_hud))
    {
        self.invisible_zombies_label_hud destroy();
        self.invisible_zombies_label_hud = undefined;
    }
}

stopInvisibleZombiesHUD()
{
    self notify("invisible_zombies_hud_end");
    self destroyInvisibleZombiesHUDElems();
}

invisibleZombiesHideLoop()
{
    level endon("invisible_zombies_end");
    level endon("game_ended");
    
    while(isDefined(level.invisible_zombies_active) && level.invisible_zombies_active)
    {
        zombies = getaiarray("axis");
        
        for(i = 0; i < zombies.size; i++)
        {
            if(isDefined(zombies[i]) && isAlive(zombies[i]))
                zombies[i] hide();
        }
        
        wait 0.25;
    }
}

invisibleZombiesTimerHUD()
{
    self endon("disconnect");
    self endon("invisible_zombies_hud_end");
    
    self destroyInvisibleZombiesHUDElems();
    
    layout = level.bo2_layout;
    timer_slot = 0;
    label_scale = 1.0;
    timer_scale = 1.35;
    label_color = (1, 1, 1);
    timer_color = (0.65, 0, 1);

    if(isDefined(layout))
    {
        if(isDefined(layout.invisible_timer_slot))
            timer_slot = layout.invisible_timer_slot;
        if(isDefined(layout.invisible_label_scale))
            label_scale = layout.invisible_label_scale;
        if(isDefined(layout.invisible_timer_scale))
            timer_scale = layout.invisible_timer_scale;
        if(isDefined(layout.invisible_label_color))
            label_color = layout.invisible_label_color;
        if(isDefined(layout.invisible_timer_color))
            timer_color = layout.invisible_timer_color;
    }

    timer_hud = newClientHudElem(self);

    if(isDefined(level.bo2_applyRightTimerHudElem))
        [[level.bo2_applyRightTimerHudElem]](timer_hud, timer_slot, 0);
    else
    {
        timer_hud.alignX = "right";
        timer_hud.alignY = "top";
        timer_hud.horzAlign = "user_right";
        timer_hud.vertAlign = "user_top";
        timer_hud.x = -12;
        timer_hud.alpha = 1;
        timer_hud.sort = 2100;
    }

    if(isDefined(level.bo2_rightTimerNumberY))
        timer_hud.y = [[level.bo2_rightTimerNumberY]](timer_slot);
    else
        timer_hud.y = 92;

    timer_hud.fontScale = timer_scale;
    timer_hud.color = timer_color;

    label_hud = newClientHudElem(self);

    if(isDefined(level.bo2_applyRightTimerHudElem))
        [[level.bo2_applyRightTimerHudElem]](label_hud, timer_slot, 0);
    else
    {
        label_hud.alignX = "right";
        label_hud.alignY = "top";
        label_hud.horzAlign = "user_right";
        label_hud.vertAlign = "user_top";
        label_hud.x = -12;
        label_hud.alpha = 1;
        label_hud.sort = 2100;
    }

    if(isDefined(level.bo2_rightTimerLabelY))
        label_hud.y = [[level.bo2_rightTimerLabelY]](timer_slot);
    else
        label_hud.y = 72;

    label_hud.fontScale = label_scale;
    label_hud.color = label_color;
    label_hud setText("Invisible Zombies:");
    
    self.invisible_zombies_timer_hud = timer_hud;
    self.invisible_zombies_label_hud = label_hud;
    
    for(i = 25; i >= 1; i--)
    {
        if(!isDefined(level.invisible_zombies_active) || !level.invisible_zombies_active)
            break;
        
        timer_hud setValue(i);
        timer_hud.color = layout.invisible_timer_color;
        
        wait 1;
    }
    
    if(isDefined(timer_hud))
        timer_hud destroy();
    if(isDefined(label_hud))
        label_hud destroy();
}
