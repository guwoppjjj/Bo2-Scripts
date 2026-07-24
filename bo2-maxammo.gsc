//==============================================================================
// BO2 - Max Ammo (bind H — wheel/bridge uses H, not T; T opens chat)
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;
#include maps\mp\zombies\_zm_powerups;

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
        player thread maxammo_command();
    }
}

maxammo_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("maxammo_notify", "maxammo");

    for(;;)
    {
        self waittill("maxammo_notify");
        self thread giveMaxAmmo();
    }
}

maxammo_is_skip_weapon(weapon)
{
    if(!isDefined(weapon) || weapon == "none")
        return true;

    if(weapon == "knife_zm" || weapon == "bowie_knife_zm" || weapon == "tazer_knuckles_zm")
        return true;

    if(isSubStr(weapon, "knife") || isSubStr(weapon, "bowie"))
        return true;

    if(isSubStr(weapon, "equip_") || isSubStr(weapon, "claymore_") || isSubStr(weapon, "cymbal_"))
        return true;

    return false;
}

maxammo_drop_powerup()
{
    forward = anglestoforward(self.angles);
    spawn_pos = self.origin + (forward * 60);
    ground_trace = bulletTrace(spawn_pos + (0, 0, 80), spawn_pos + (0, 0, -200), false, undefined);

    if(isDefined(ground_trace["position"]))
        spawn_pos = ground_trace["position"] + (0, 0, 8);

    if(isDefined(level.zombie_powerup_drop))
        level thread [[level.zombie_powerup_drop]](spawn_pos, "full_ammo");
    else
        level thread maps\mp\zombies\_zm_powerups::specific_powerup_drop("full_ammo", spawn_pos);
}

giveMaxAmmo()
{
    self endon("disconnect");

    if(isDefined(level.bo2_wheel_refillAllWeapons))
        [[level.bo2_wheel_refillAllWeapons]](self);
    else
    {
        player_weapons = self getweaponslist();

        for(i = 0; i < player_weapons.size; i++)
        {
            weapon = player_weapons[i];

            if(self maxammo_is_skip_weapon(weapon))
                continue;

            self givemaxammo(weapon);
        }
    }

    self thread maxammo_drop_powerup();

    self playLocalSound("zmb_cha_ching");

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Max Ammo");
    else
        self iprintln("^7Viewer sent ^6Max Ammo");
}

