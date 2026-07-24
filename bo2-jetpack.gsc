//==============================================================================
// BO2 - Jetpack (toggle, 25s timer HUD like invisible zombies)
// Usage: bind F8 "jetpack" in console / tt.cfg
// Space = thrust up | Crouch = thrust down (while jetpack is on)
// Velocity-only — no global gravity dvars (those freeze horizontal movement in air).
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

init()
{
    level thread jetpack_levelBootstrap();
    level thread onPlayerConnect();
}

jetpack_levelBootstrap()
{
    wait 2;
    jetpack_forceNormalGravity();
}

onPlayerConnect()
{
    level endon("game_ended");
    for(;;)
    {
        level waittill("connected", player);
        player.jetpack_active = false;
        player thread jetpack_playerBootstrap();
        player thread jetpack_command();
        player thread jetpack_death_cleanup();
    }
}

jetpack_playerBootstrap()
{
    self endon("disconnect");

    wait 1.5;

    if(isDefined(self.jetpack_active) && self.jetpack_active)
        return;

    jetpack_forceNormalGravity();
    self setMoveSpeedScale(1.0);
}

jetpack_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("jetpack_notify", "jetpack");

    for(;;)
    {
        self waittill("jetpack_notify");

        if(isDefined(self.jetpack_active) && self.jetpack_active)
            self jetpack_disable();
        else
            self jetpack_enable();
    }
}

jetpack_death_cleanup()
{
    self endon("disconnect");

    for(;;)
    {
        self waittill("death");

        if(isDefined(self.jetpack_active) && self.jetpack_active)
            self jetpack_disable();
    }
}

jetpack_enable()
{
    if(!isAlive(self))
        return;

    if(isDefined(self.jetpack_active) && self.jetpack_active)
        return;

    self.jetpack_active = true;
    self notify("jetpack_off");
    self notify("jetpack_hud_end");

    self setMoveSpeedScale(1.0);

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Jetpack");
    else
        self iprintln("^7Viewer sent ^6Jetpack");

    self playLocalSound("zmb_whoosh");

    self thread jetpack_thrust_loop();
    self thread jetpack_fall_soft_loop();
    self thread jetpack_movement_guard();
    self thread jetpackTimerHUD();
    self thread jetpack_duration_watch();
}

jetpack_disable()
{
    if(!isDefined(self.jetpack_active) || !self.jetpack_active)
        return;

    self.jetpack_active = false;

    self jetpack_destroyHUDElems();
    self jetpack_forceLand();
    self jetpack_resetMovement();
    self jetpack_resetPlayerMoveSpeed();
    self thread jetpack_landing_protect();

    self notify("jetpack_off");
    self notify("jetpack_hud_end");

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Jetpack Off");
    else
        self iprintln("^7Viewer sent ^6Jetpack Off");
}

jetpack_movement_guard()
{
    self endon("disconnect");
    self endon("death");
    self endon("jetpack_off");

    while(isDefined(self.jetpack_active) && self.jetpack_active)
    {
        if(isAlive(self))
            self setMoveSpeedScale(1.0);

        wait 0.2;
    }
}

jetpack_forceLand()
{
    if(!isAlive(self))
        return;

    if(self isOnGround())
        return;

    velocity = self getVelocity();
    self setVelocity((velocity[0], velocity[1], -200));
}

jetpack_landing_protect()
{
    self endon("disconnect");
    self endon("death");

    if(!isAlive(self))
        return;

    protected_health = self.health;
    protected_max = self.maxhealth;

    if(!isDefined(protected_health) || protected_health < 1)
        return;

    wait_ticks = 0;

    while(isAlive(self) && !self isOnGround() && wait_ticks < 80)
    {
        wait 0.05;
        wait_ticks++;
    }

    guard_ticks = 40;

    while(isAlive(self) && guard_ticks > 0)
    {
        if(self.health < protected_health)
            self.health = protected_health;

        if(isDefined(protected_max) && self.maxhealth < protected_max)
            self setmaxhealth(protected_max);

        wait 0.05;
        guard_ticks--;
    }
}

jetpack_resetMovement()
{
    if(!isAlive(self))
        return;

    velocity = self getVelocity();
    z_vel = velocity[2];

    if(z_vel > 0)
        z_vel = 0;
    else if(z_vel < -320)
        z_vel = -320;

    self setVelocity((velocity[0], velocity[1], z_vel));
}

jetpack_forceNormalGravity()
{
    setDvar("g_gravity", "800");
    setDvar("bg_gravity", "800");
    setDvar("jump_height", "39");
    setDvar("jump_slowdownEnable", "0");
    setDvar("jump_ladderPushVel", "128");
    setDvar("jump_spreadAdd", "64");
}

jetpack_resetPlayerMoveSpeed()
{
    if(!isAlive(self))
        return;

    self setMoveSpeedScale(1.0);
}

jetpack_getDuration()
{
    duration = 25;
    layout = level.bo2_layout;

    if(isDefined(layout) && isDefined(layout.jetpack_duration))
        duration = layout.jetpack_duration;

    if(duration < 1)
        duration = 1;

    return duration;
}

jetpack_destroyHUDElems()
{
    if(isDefined(self.jetpack_timer_hud))
    {
        self.jetpack_timer_hud destroy();
        self.jetpack_timer_hud = undefined;
    }

    if(isDefined(self.jetpack_label_hud))
    {
        self.jetpack_label_hud destroy();
        self.jetpack_label_hud = undefined;
    }
}

jetpack_duration_watch()
{
    self endon("disconnect");
    self endon("death");
    self endon("jetpack_off");

    wait jetpack_getDuration();

    if(isDefined(self.jetpack_active) && self.jetpack_active)
        self jetpack_disable();
}

jetpackTimerHUD()
{
    self endon("disconnect");
    self endon("jetpack_hud_end");

    self jetpack_destroyHUDElems();

    layout = level.bo2_layout;
    timer_slot = 1;
    label_scale = 1.0;
    timer_scale = 1.35;
    label_color = (1, 1, 1);
    timer_color = (0.2, 0.75, 1);

    if(isDefined(layout))
    {
        if(isDefined(layout.jetpack_timer_slot))
            timer_slot = layout.jetpack_timer_slot;
        if(isDefined(layout.jetpack_label_scale))
            label_scale = layout.jetpack_label_scale;
        if(isDefined(layout.jetpack_timer_scale))
            timer_scale = layout.jetpack_timer_scale;
        if(isDefined(layout.jetpack_label_color))
            label_color = layout.jetpack_label_color;
        if(isDefined(layout.jetpack_timer_color))
            timer_color = layout.jetpack_timer_color;
    }

    timer_hud = newClientHudElem(self);

    if(isDefined(level.bo2_applyRightTimerHudElem))
        [[level.bo2_applyRightTimerHudElem]](timer_hud, timer_slot, 1);
    else
    {
        timer_hud.alignX = "right";
        timer_hud.alignY = "top";
        timer_hud.horzAlign = "user_right";
        timer_hud.vertAlign = "user_top";
        timer_hud.x = -12;
        timer_hud.alpha = 1;
        timer_hud.sort = 2101;
    }

    if(isDefined(level.bo2_rightTimerNumberY))
        timer_hud.y = [[level.bo2_rightTimerNumberY]](timer_slot);
    else
        timer_hud.y = 150;

    timer_hud.fontScale = timer_scale;
    timer_hud.color = timer_color;

    label_hud = newClientHudElem(self);

    if(isDefined(level.bo2_applyRightTimerHudElem))
        [[level.bo2_applyRightTimerHudElem]](label_hud, timer_slot, 1);
    else
    {
        label_hud.alignX = "right";
        label_hud.alignY = "top";
        label_hud.horzAlign = "user_right";
        label_hud.vertAlign = "user_top";
        label_hud.x = -12;
        label_hud.alpha = 1;
        label_hud.sort = 2101;
    }

    if(isDefined(level.bo2_rightTimerLabelY))
        label_hud.y = [[level.bo2_rightTimerLabelY]](timer_slot);
    else
        label_hud.y = 130;

    label_hud.fontScale = label_scale;
    label_hud.color = label_color;
    label_hud setText("Jetpack:");

    self.jetpack_timer_hud = timer_hud;
    self.jetpack_label_hud = label_hud;

    duration = jetpack_getDuration();

    for(i = duration; i >= 1; i--)
    {
        if(!isDefined(self.jetpack_active) || !self.jetpack_active)
            break;

        timer_hud setValue(i);
        timer_hud.color = timer_color;

        wait 1;
    }

    if(isDefined(self.jetpack_active) && self.jetpack_active)
        self jetpack_disable();
    else
        self jetpack_destroyHUDElems();
}

jetpack_wantsThrustUp()
{
    if(self jumpbuttonpressed())
        return true;

    if(self usebuttonpressed())
        return true;

    return false;
}

jetpack_thrust_loop()
{
    self endon("disconnect");
    self endon("death");
    self endon("jetpack_off");

    for(;;)
    {
        if(!isDefined(self.jetpack_active) || !self.jetpack_active)
            return;

        if(!isAlive(self))
            return;

        // Only change vertical velocity in the air — keeps WASD strafe working.
        if(!self isOnGround())
        {
            velocity = self getVelocity();

            if(self jetpack_wantsThrustUp())
            {
                self setVelocity((velocity[0], velocity[1], velocity[2] + 34));
            }
            else
            {
                stance = self getStance();

                if(stance == "crouch" || stance == "prone")
                    self setVelocity((velocity[0], velocity[1], velocity[2] - 22));
            }
        }

        wait 0.05;
    }
}

jetpack_fall_soft_loop()
{
    self endon("disconnect");
    self endon("death");
    self endon("jetpack_off");

    for(;;)
    {
        if(!isDefined(self.jetpack_active) || !self.jetpack_active)
            return;

        if(!self isOnGround())
        {
            velocity = self getVelocity();
            z_vel = velocity[2];

            if(z_vel < -90)
            {
                new_z = z_vel + 45;

                if(new_z > -25)
                    new_z = -25;

                self setVelocity((velocity[0], velocity[1], new_z));
            }
        }

        wait 0.05;
    }
}
