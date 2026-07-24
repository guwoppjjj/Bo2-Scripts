//==============================================================================
// BO2 (Plutonium) - Zombie Rampage
// All zombies sprint at you (insane speed + velocity slam) for 50s, then explode.
// Usage: bind 1 "zombierampage"  |  exec tt.cfg
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

#define RAMPAGE_DURATION 50
#define RAMPAGE_ZOMBIE_SPEED_SCALE 100.0
#define RAMPAGE_CHASE_INTERVAL 0.01
#define RAMPAGE_INSANE_FLAT_SPEED 1400
#define RAMPAGE_VELOCITY_BOOST 1400
#define RAMPAGE_VELOCITY_PUSH_CAP 40.0
#define RAMPAGE_MIN_PUSH_DIST 8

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
        player thread zombierampage_command();
        player thread zombierampage_death_cleanup();
    }
}

zombierampage_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("zombierampage_notify", "zombierampage");

    for(;;)
    {
        self waittill("zombierampage_notify");

        if(isDefined(level.zombie_rampage_active) && level.zombie_rampage_active)
        {
            self iprintln("^1Zombie Rampage already active!");
            continue;
        }

        self thread zombierampage_start();
    }
}

zombierampage_death_cleanup()
{
    self endon("disconnect");

    for(;;)
    {
        self waittill("death");

        if(isDefined(level.zombie_rampage_owner) && level.zombie_rampage_owner == self)
            self zombierampage_end_event();
    }
}

zombierampage_start()
{
    self endon("disconnect");
    self endon("death");

    level.zombie_rampage_active = true;
    level.zombie_rampage_owner = self;
    self.zombie_rampage_ending = undefined;

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Zombie Rampage");
    else
        self iprintln("^1INSANE ZOMBIE RAMPAGE — RUN!");

    if(isDefined(level.bo2_notifyHudLayoutChanged))
        [[level.bo2_notifyHudLayoutChanged]]();

    self thread zombierampage_timer_hud();
    level thread zombierampage_chase_loop(self);
    self thread zombierampage_screen_shake();

    wait RAMPAGE_DURATION;

    self zombierampage_end_event();
}

zombierampage_end_event()
{
    if(isDefined(self.zombie_rampage_ending) && self.zombie_rampage_ending)
        return;

    self.zombie_rampage_ending = true;

    level.zombie_rampage_active = false;
    level.zombie_rampage_owner = undefined;

    self zombierampage_stop_hud();

    self notify("zombie_rampage_player_end");
    level notify("zombie_rampage_end");

    if(isDefined(level.bo2_notifyHudLayoutChanged))
        [[level.bo2_notifyHudLayoutChanged]]();

    zombierampage_restore_all_zombies();
    level thread zombierampage_mass_explosion(self);

    if(isAlive(self))
        self iprintln("^3Rampage over — zombies detonated!");
}

zombierampage_chase_loop(target_player)
{
    level endon("game_ended");
    level endon("zombie_rampage_end");
    target_player endon("disconnect");
    target_player endon("death");

    while(isDefined(level.zombie_rampage_active) && level.zombie_rampage_active)
    {
        zombies = zombierampage_get_zombies();

        for(i = 0; i < zombies.size; i++)
        {
            zombie = zombies[i];

            if(!zombierampage_is_valid_zombie(zombie))
                continue;

            zombie maps\mp\zombies\_zm_utility::set_zombie_run_cycle("sprint");
            zombie.zombie_move_speed = "sprint";
            zombie.needs_run_update = true;
            zombie setMoveSpeedScale(RAMPAGE_ZOMBIE_SPEED_SCALE);
            zombie.zombie_rampage_boosted = true;
            zombie.custom_goalradius_override = 1000000;
            zombie.goalradius = 1000000;
            zombie.favoriteenemy = target_player;
            zombie setgoalpos(target_player.origin);
            zombierampage_apply_insane_speed(zombie, target_player);
            zombie notify("stop_find_flesh");
            zombie notify("zombie_acquire_enemy");
        }

        wait RAMPAGE_CHASE_INTERVAL;
    }
}

zombierampage_apply_insane_speed(zombie, target_player)
{
    if(!isDefined(zombie) || !isAlive(zombie))
        return;

    if(!isDefined(target_player) || !isAlive(target_player))
        return;

    to_target = target_player.origin - zombie.origin;
    flat = (to_target[0], to_target[1], 0);
    flat_dist = length(flat);

    if(flat_dist < RAMPAGE_MIN_PUSH_DIST)
        return;

    dir_x = flat[0] / flat_dist;
    dir_y = flat[1] / flat_dist;
    velocity = zombie getVelocity();

    // Hard slam toward player — feels much faster than move speed scale alone.
    flat_speed = RAMPAGE_INSANE_FLAT_SPEED;

    if(flat_dist > 512)
        flat_speed = RAMPAGE_INSANE_FLAT_SPEED * 1.25;
    else if(flat_dist > 256)
        flat_speed = RAMPAGE_INSANE_FLAT_SPEED * 1.1;

    push = RAMPAGE_VELOCITY_BOOST / flat_dist;

    if(push > RAMPAGE_VELOCITY_PUSH_CAP)
        push = RAMPAGE_VELOCITY_PUSH_CAP;

    zombie setVelocity((dir_x * flat_speed + (flat[0] * push), dir_y * flat_speed + (flat[1] * push), velocity[2]));
}

zombierampage_restore_all_zombies()
{
    zombies = zombierampage_get_zombies();

    for(i = 0; i < zombies.size; i++)
    {
        zombie = zombies[i];

        if(!zombierampage_is_valid_zombie(zombie))
            continue;

        if(!isDefined(zombie.zombie_rampage_boosted) || !zombie.zombie_rampage_boosted)
            continue;

        zombie setMoveSpeedScale(1.0);
        zombie.zombie_rampage_boosted = undefined;
        zombie.custom_goalradius_override = undefined;
        zombie.goalradius = undefined;
        zombie.needs_run_update = undefined;
    }
}

zombierampage_mass_explosion(attacker)
{
    zombies = zombierampage_get_zombies();

    for(i = 0; i < zombies.size; i++)
    {
        zombie = zombies[i];

        if(!zombierampage_is_valid_zombie(zombie))
            continue;

        origin = zombie.origin;
        zombierampage_play_explosion_fx(origin);

        if(isDefined(attacker) && isAlive(attacker))
            zombie dodamage(zombie.health + 9999, origin, attacker, attacker, "none", "MOD_EXPLOSIVE");
        else
            zombie dodamage(zombie.health + 9999, origin);

        wait 0.03;
    }

    if(isDefined(attacker) && isAlive(attacker))
        attacker playlocalsound("zmb_cha_ching");
}

zombierampage_play_explosion_fx(origin)
{
    if(isDefined(level._effect["grenade_explosion"]))
        playfx(level._effect["grenade_explosion"], origin);
    else if(isDefined(level._effect["def_explosion"]))
        playfx(level._effect["def_explosion"], origin);
}

zombierampage_screen_shake()
{
    self endon("disconnect");
    self endon("zombie_rampage_player_end");

    for(i = 0; i < RAMPAGE_DURATION * 2; i++)
    {
        if(!isAlive(self))
            return;

        angles = self getPlayerAngles();
        shake_pitch = randomfloatrange(-2, 2);
        shake_yaw = randomfloatrange(-2, 2);
        self setPlayerAngles((angles[0] + shake_pitch, angles[1] + shake_yaw, angles[2]));
        wait 0.5;
    }
}

zombierampage_get_zombies()
{
    if(isDefined(level.zombie_team))
        return getaiarray(level.zombie_team);

    enemies = get_round_enemy_array();
    if(isDefined(enemies) && enemies.size > 0)
        return enemies;

    return getaiarray("axis");
}

zombierampage_is_valid_zombie(zombie)
{
    if(!isDefined(zombie) || !isAlive(zombie))
        return false;

    if(isDefined(zombie.is_mechz) && zombie.is_mechz)
        return false;

    if(isDefined(zombie.is_ghost) && zombie.is_ghost)
        return false;

    if(isDefined(level.sloth) && zombie == level.sloth)
        return false;

    return true;
}

zombierampage_timer_hud()
{
    self endon("disconnect");
    self endon("zombie_rampage_player_end");
    self endon("zombie_rampage_hud_end");

    self zombierampage_destroy_hud();

    layout = level.bo2_layout;
    timer_slot = 3;
    label_scale = 1.0;
    timer_scale = 1.35;
    label_color = (1, 1, 1);
    timer_color = (1, 0.35, 0.15);

    if(isDefined(layout))
    {
        if(isDefined(layout.rampage_timer_slot))
            timer_slot = layout.rampage_timer_slot;
        if(isDefined(layout.rampage_label_scale))
            label_scale = layout.rampage_label_scale;
        if(isDefined(layout.rampage_timer_scale))
            timer_scale = layout.rampage_timer_scale;
        if(isDefined(layout.rampage_label_color))
            label_color = layout.rampage_label_color;
        if(isDefined(layout.rampage_timer_color))
            timer_color = layout.rampage_timer_color;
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
        timer_hud.y = 208;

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
        label_hud.y = 188;

    label_hud.fontScale = label_scale;
    label_hud.color = label_color;
    label_hud setText("Zombie Rampage:");

    self.zombie_rampage_timer_hud = timer_hud;
    self.zombie_rampage_label_hud = label_hud;

    for(i = RAMPAGE_DURATION; i >= 1; i--)
    {
        if(!isDefined(level.zombie_rampage_active) || !level.zombie_rampage_active)
            break;

        timer_hud setValue(i);
        timer_hud.color = timer_color;
        wait 1;
    }

    if(isDefined(timer_hud))
        timer_hud destroy();

    if(isDefined(label_hud))
        label_hud destroy();

    self.zombie_rampage_timer_hud = undefined;
    self.zombie_rampage_label_hud = undefined;
}

zombierampage_stop_hud()
{
    self zombierampage_destroy_hud();
    self notify("zombie_rampage_hud_end");
}

zombierampage_destroy_hud()
{
    if(isDefined(self.zombie_rampage_timer_hud))
    {
        self.zombie_rampage_timer_hud destroy();
        self.zombie_rampage_timer_hud = undefined;
    }

    if(isDefined(self.zombie_rampage_label_hud))
    {
        self.zombie_rampage_label_hud destroy();
        self.zombie_rampage_label_hud = undefined;
    }
}
