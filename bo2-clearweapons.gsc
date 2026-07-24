//==============================================================================
// BO2 - Clear Weapons Command
// Usage: bind key "clearweapons" in console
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
        player thread clearweapons_command();
    }
}

clearweapons_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("clearweapons_notify", "clearweapons");
    
    for(;;)
    {
        self waittill("clearweapons_notify");
        self thread clearWeaponsAndPoints();
    }
}

clearWeaponsAndPoints()
{
    player_weapons = self getweaponslist();
    weapons_removed = 0;
    
    // Remove all weapons except knife, bowie knife, and galvaknuckles
    for(i = 0; i < player_weapons.size; i++)
    {
        current_weapon = player_weapons[i];
        if(!isDefined(current_weapon) || current_weapon == "none")
            continue;
        
        // Keep knife variants
        if(current_weapon == "knife_zm" || 
           current_weapon == "bowie_knife_zm" || 
           current_weapon == "tazer_knuckles_zm")
            continue;
            
        self takeweapon(current_weapon);
        weapons_removed++;
    }
    
    // Small delay to ensure weapons are properly cleared
    wait 0.1;
    
    // Give M1911 and ensure it's properly equipped
    self giveweapon("m1911_zm");
    wait 0.05;
    self givemaxammo("m1911_zm");
    wait 0.05;
    self switchtoweapon("m1911_zm");
    
    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Clear Weapons");
    else
        self iprintln("^7Viewer sent ^6Clear Weapons");
}
