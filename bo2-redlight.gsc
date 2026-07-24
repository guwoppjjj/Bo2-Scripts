//==============================================================================
// BO2 - Red Light Green Light (30s)
// Usage: bind / "redlight"  |  exec tt.cfg
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

// Duration: 60 seconds (original wheel)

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
        player.red_light_active = false;
        player thread redlight_command();
        player thread redlight_death_cleanup();
    }
}

redlight_cleanup()
{
    self.red_light_active = false;
    self.redlight_running_session = undefined;
    self notify("stop_redlight");

    if(isDefined(self.light_hud))
    {
        self.light_hud destroy();
        self.light_hud = undefined;
    }

    if(isDefined(level.bo2_endEventBanner))
        self [[level.bo2_endEventBanner]]("Red Light Green Light");
}

redlight_death_cleanup()
{
    self endon("disconnect");

    for(;;)
    {
        self waittill("death");
        self redlight_cleanup();
    }
}

redlight_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("redlight_notify", "redlight");

    for(;;)
    {
        self waittill("redlight_notify");
        if(isDefined(level.bo2_viewerSentChat))
            self [[level.bo2_viewerSentChat]]("Red Light Green Light");
        else
            self iprintln("^7Viewer sent ^1Red Light Green Light");
        self redlight_cleanup();
        wait 0.05;
        self thread redLightGreenLight();
    }
}

redLightGreenLight()
{
    self endon("disconnect");
    self endon("death");

    session = randomint(999999);
    self.redlight_running_session = session;
    self.red_light_active = true;
    self.current_light = "GREEN";
    self.last_position = self.origin;

    if(isDefined(level.bo2_addEventBanner))
        self [[level.bo2_addEventBanner]]("Red Light Green Light", "Red Light Green Light", 60, false);

    self.light_hud = newClientHudElem(self);
    self.light_hud.alignX = "center";
    self.light_hud.alignY = "middle";
    self.light_hud.horzAlign = "center";
    self.light_hud.vertAlign = "middle";
    self.light_hud.x = 0;
    self.light_hud.y = -50;
    self.light_hud.fontScale = 3.0;
    self.light_hud.color = (0, 1, 0);
    self.light_hud.alpha = 1;
    self.light_hud.sort = 1001;
    self.light_hud setText("GREEN LIGHT");

    self thread monitorRedLightMovement();
    self thread redLightGreenLightCycle();

    for(i = 0; i < 60; i++)
    {
        if(!isDefined(self.redlight_running_session) || self.redlight_running_session != session)
            return;

        wait 1;
    }

    if(!isDefined(self.redlight_running_session) || self.redlight_running_session != session)
        return;

    self redlight_cleanup();
}

redLightGreenLightCycle()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_redlight");

    green_time = 8.0;
    red_time = 4.0;

    while(isDefined(self.red_light_active) && self.red_light_active)
    {
        if(!isDefined(self.light_hud))
            return;

        self.current_light = "GREEN";
        self.light_hud setText("GREEN LIGHT");
        self.light_hud.color = (0, 1, 0);
        self playLocalSound("zmb_powerup_grabbed");

        wait green_time;

        if(!isDefined(self.red_light_active) || !self.red_light_active)
            break;

        if(!isDefined(self.light_hud))
            return;

        self.current_light = "RED";
        self.light_hud setText("RED LIGHT");
        self.light_hud.color = (1, 0, 0);
        self.last_position = self.origin;
        self playLocalSound("weap_ak74u_fire_npc");

        wait red_time;

        green_time = green_time * 0.8;
        red_time = red_time * 0.9;

        if(green_time < 2.0)
            green_time = 2.0;
        if(red_time < 1.0)
            red_time = 1.0;
    }
}

monitorRedLightMovement()
{
    self endon("disconnect");
    self endon("death");
    self endon("stop_redlight");

    while(isDefined(self.red_light_active) && self.red_light_active)
    {
        if(self.current_light == "RED")
        {
            current_pos = self.origin;
            distance_moved = distance(current_pos, self.last_position);

            if(distance_moved > 50)
            {
                self DoDamage(50, self.origin);
                self playLocalSound("zmb_cha_ching");
                self thread flashRedScreen();
                self.last_position = current_pos;
            }
        }

        wait 0.1;
    }
}

flashRedScreen()
{
    self endon("disconnect");
    self endon("death");

    flash_overlay = newClientHudElem(self);
    flash_overlay.x = 0;
    flash_overlay.y = 0;
    flash_overlay.alignX = "left";
    flash_overlay.alignY = "top";
    flash_overlay.horzAlign = "fullscreen";
    flash_overlay.vertAlign = "fullscreen";
    flash_overlay setShader("white", 640, 480);
    flash_overlay.color = (1, 0, 0);
    flash_overlay.alpha = 0.7;
    flash_overlay.sort = 1002;

    wait 0.2;

    flash_overlay fadeOverTime(0.3);
    flash_overlay.alpha = 0;

    wait 0.3;

    if(isDefined(flash_overlay))
        flash_overlay destroy();
}
