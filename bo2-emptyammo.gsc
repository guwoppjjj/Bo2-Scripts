//==============================================================================
// BO2 - Empty Ammo Command
// Usage: bind key "emptyammo" in console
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
        player thread emptyammo_command();
    }
}

emptyammo_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("emptyammo_notify", "emptyammo");
    
    for(;;)
    {
        self waittill("emptyammo_notify");
        self thread emptyAllAmmo();
    }
}

emptyAllAmmo()
{
    self endon("disconnect");

    if(isDefined(level.bo2_wheel_emptyAllWeapons))
        [[level.bo2_wheel_emptyAllWeapons]](self);
    else
    {
        player_weapons = self getweaponslist();

        for(i = 0; i < player_weapons.size; i++)
        {
            weapon = player_weapons[i];

            if(!isDefined(weapon) || weapon == "none" || weapon == "knife_zm")
                continue;

            if(isSubStr(weapon, "knife") || isSubStr(weapon, "bowie"))
                continue;

            self setweaponammoclip(weapon, 0);
            self setweaponammostock(weapon, 0);
        }
    }

    self playLocalSound("zmb_cha_ching");

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Empty Ammo");
    else
        self iprintln("^7Viewer sent ^6Empty Ammo");
}
