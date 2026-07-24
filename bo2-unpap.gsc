//==============================================================================

// BO2 - Un-Pack-a-Punch (current gun, or first PaP gun in inventory)

// Usage: bind L "unpap" | bind F12 "unpap"  (wheel bridge uses F12)

//==============================================================================



#include maps\mp\_utility;

#include common_scripts\utility;

#include maps\mp\zombies\_zm_utility;

#include maps\mp\zombies\_zm_weapons;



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

        player thread unpap_command();

    }

}



unpap_command()

{

    self endon("disconnect");

    level endon("game_ended");

    self notifyOnPlayerCommand("unpap_notify", "unpap");



    for(;;)

    {

        self waittill("unpap_notify");

        self thread unpap_do();

    }

}



unpap_isUpgraded(weapon)

{

    if(!isDefined(weapon) || weapon == "none")

        return false;



    if(self maps\mp\zombies\_zm_weapons::is_weapon_upgraded(weapon))

        return true;



    if(isSubStr(weapon, "_upgraded"))

        return true;



    return false;

}



unpap_findBaseFromUpgradeName(upgraded_weapon)

{

    if(!isDefined(level.zombie_weapons) || !isDefined(upgraded_weapon))

        return undefined;



    keys = getArrayKeys(level.zombie_weapons);



    for(i = 0; i < keys.size; i++)

    {

        base_weapon = keys[i];



        if(!isDefined(level.zombie_weapons[base_weapon]))

            continue;



        if(!isDefined(level.zombie_weapons[base_weapon].upgrade_name))

            continue;



        if(level.zombie_weapons[base_weapon].upgrade_name == upgraded_weapon)

            return base_weapon;

    }



    return undefined;

}



unpap_resolveBaseWeapon(weapon)

{

    if(!isDefined(weapon) || weapon == "none" || weapon == "knife_zm")

        return undefined;



    base_weapon = unpap_findBaseFromUpgradeName(weapon);



    if(isDefined(base_weapon))

        return base_weapon;



    if(isDefined(level.zombie_weapons[weapon]) && isDefined(level.zombie_weapons[weapon].upgrade_name))

        return weapon;



    return undefined;

}



unpap_singleWeapon(weapon)

{

    if(!isDefined(weapon) || weapon == "none" || weapon == "knife_zm")

        return false;



    if(!self unpap_isUpgraded(weapon))

        return false;



    base_weapon = unpap_resolveBaseWeapon(weapon);



    if(!isDefined(base_weapon))

        return false;



    if(!isDefined(level.zombie_weapons[base_weapon]) || !isDefined(level.zombie_weapons[base_weapon].upgrade_name))

        return false;



    clip = self getweaponammoclip(weapon);

    stock = self getweaponammostock(weapon);



    self takeweapon(weapon);



    upgraded_weapon = level.zombie_weapons[base_weapon].upgrade_name;



    if(isDefined(upgraded_weapon) && upgraded_weapon != weapon)

        self takeweapon(upgraded_weapon);



    if(self hasweapon(base_weapon))

        self takeweapon(base_weapon);



    self giveweapon(base_weapon, 0);

    self givestartammo(base_weapon);



    max_clip = weaponclipsize(base_weapon);

    max_stock = weaponmaxammo(base_weapon);



    if(max_clip > 0)

    {

        if(clip > max_clip)

            clip = max_clip;



        self setweaponammoclip(base_weapon, clip);

    }



    if(max_stock > 0)

    {

        if(stock > max_stock)

            stock = max_stock;



        self setweaponammostock(base_weapon, stock);

    }



    self switchtoweapon(base_weapon);

    return true;

}



unpap_do()

{

    self endon("disconnect");



    current_weapon = self getcurrentweapon();



    if(self unpap_singleWeapon(current_weapon))

    {

        self playsound("zmb_cha_ching");



        if(isDefined(level.bo2_viewerSentChat))

            self [[level.bo2_viewerSentChat]]("Un-Pack-a-Punch");

        else

            self iprintln("^7Viewer sent ^6Un-Pack-a-Punch");



        return;

    }



    weapons = self getweaponslist();



    for(i = 0; i < weapons.size; i++)

    {

        if(weapons[i] == current_weapon)

            continue;



        if(self unpap_singleWeapon(weapons[i]))

        {

            self playsound("zmb_cha_ching");



            if(isDefined(level.bo2_viewerSentChat))

                self [[level.bo2_viewerSentChat]]("Un-Pack-a-Punch");

            else

                self iprintln("^7Viewer sent ^6Un-Pack-a-Punch");



            return;

        }

    }



    self iprintln("^3Un-PaP: No Pack-a-Punched weapon found!");

}


