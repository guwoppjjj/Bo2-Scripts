//==============================================================================
// BO2 Wheel — shared helpers (loaded with other bo2-*.gsc scripts)
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;

init()
{
    level.bo2_wheel_isKeepWeapon = ::bo2_wheel_isKeepWeapon;
    level.bo2_wheel_refillAllWeapons = ::bo2_wheel_refillAllWeapons;
    level.bo2_wheel_emptyAllWeapons = ::bo2_wheel_emptyAllWeapons;
}

bo2_wheel_isKeepWeapon(weapon)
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

bo2_wheel_refillAllWeapons(player)
{
    if(!isDefined(player))
        return;

    weapons = player getweaponslist();

    for(i = 0; i < weapons.size; i++)
    {
        weapon = weapons[i];

        if([[level.bo2_wheel_isKeepWeapon]](weapon))
            continue;

        player givemaxammo(weapon);
    }
}

bo2_wheel_emptyAllWeapons(player)
{
    if(!isDefined(player))
        return;

    weapons = player getweaponslist();

    for(i = 0; i < weapons.size; i++)
    {
        weapon = weapons[i];

        if([[level.bo2_wheel_isKeepWeapon]](weapon))
            continue;

        player setweaponammoclip(weapon, 0);
        player setweaponammostock(weapon, 0);
    }
}
