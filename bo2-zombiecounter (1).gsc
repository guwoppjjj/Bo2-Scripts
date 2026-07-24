//==============================================================================
// BO2 - Zombie Counter
// Shows remaining zombies at bottom-center (position in bo2-hud-layout.gsc)
// No keybind needed - loads automatically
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
        player thread zombieCounterHUD();
    }
}

zombieCounterHUD()
{
    self endon("disconnect");
    level endon("game_ended");

    self waittill("spawned_player");

    layout = level.bo2_layout;
    if(!isDefined(layout))
    {
        layout = spawnStruct();
        layout.zombie_counter_x = 0;
        layout.zombie_counter_y = 22;
        layout.zombie_counter_scale = 1.35;
        layout.zombie_counter_sort = 2100;
    }

    hud = newClientHudElem(self);
    hud.alignX         = "center";
    hud.alignY         = "bottom";
    hud.horzAlign      = "center";
    hud.vertAlign      = "bottom";
    hud.x              = layout.zombie_counter_x;
    hud.y              = layout.zombie_counter_y;
    hud.fontScale      = layout.zombie_counter_scale;
    hud.alpha          = 1;
    hud.sort           = layout.zombie_counter_sort;
    hud.hideWhenInMenu = true;

    while(true)
    {
        enemies = get_round_enemy_array().size + level.zombie_total;

        if(enemies > 0)
            hud setText("^7Zombies: ^1" + enemies);
        else
            hud setText("^7Zombies: ^20");

        wait 0.05;
    }
}
