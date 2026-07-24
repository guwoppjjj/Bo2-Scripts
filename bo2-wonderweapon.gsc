//==============================================================================
// BO2 - Wonder Weapon Giver
// Usage: bind key "wonderweapon" in console
// Gives the appropriate wonder weapon for the current map
// Origins (zm_tomb): random Ray Gun, Ray Gun Mark II, or one of the 4 staffs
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
        player thread wonderweapon_command();
    }
}

wonderweapon_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("wonderweapon_notify", "wonderweapon");
    
    for(;;)
    {
        self waittill("wonderweapon_notify");
        self thread giveWonderWeapon();
    }
}

bo2_printViewerSent(command_name)
{
    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]](command_name);
    else
        self iprintln("^7Viewer sent ^6" + command_name);
}

giveWonderWeapon()
{
    mapname = getDvar("mapname");
    
    if(mapname == "zm_transit")
    {
        self giveJetGun();
        self bo2_printViewerSent("Wonder Weapon");
        return;
    }
    
    if(mapname == "zm_tomb")
        wonder_weapon = getRandomOriginsWonderWeapon();
    else
        wonder_weapon = getWonderWeaponForMap(mapname);
    
    if(!isDefined(wonder_weapon))
    {
        self iprintln("^1No wonder weapon available for this map!");
        return;
    }
    
    self smartWeaponReplacement(wonder_weapon);

    if(isDefined(level.bo2_wheel_refillAllWeapons))
        self [[level.bo2_wheel_refillAllWeapons]](self);

    self playLocalSound("zmb_cha_ching");
    self bo2_printViewerSent("Wonder Weapon");
}

smartWeaponReplacement(wonder_weapon)
{
    // Get current weapons
    primaries = self getWeaponsListPrimaries();
    current_weapon = self getCurrentWeapon();
    
    // Filter out knife from primaries to get actual weapon slots
    weapon_slots = [];
    starting_pistols = [];
    starting_pistols[0] = "m1911_zm";
    starting_pistols[1] = "mauser_zm"; 
    starting_pistols[2] = "python_zm";
    
    for(i = 0; i < primaries.size; i++)
    {
        weapon = primaries[i];
        is_knife = isSubStr(weapon, "knife") || isSubStr(weapon, "bowie");
        
        // Only count non-knife weapons (including starting pistols)
        if(!is_knife)
        {
            weapon_slots[weapon_slots.size] = weapon;
        }
    }
    
    // Check if current weapon is a starting pistol
    is_current_starting = false;
    for(j = 0; j < starting_pistols.size; j++)
    {
        if(current_weapon == starting_pistols[j])
        {
            is_current_starting = true;
            break;
        }
    }
    
    // Determine replacement strategy based on weapon slots
    if(weapon_slots.size == 0)
    {
        // No weapons at all - just give wonder weapon
        self giveWeapon(wonder_weapon.primary);
        self switchToWeapon(wonder_weapon.primary);
    }
    else if(weapon_slots.size == 1)
    {
        // One weapon slot used
        weapon_in_slot = weapon_slots[0];
        
        // Check if it's a starting pistol
        is_starting_pistol = false;
        for(j = 0; j < starting_pistols.size; j++)
        {
            if(weapon_in_slot == starting_pistols[j])
            {
                is_starting_pistol = true;
                break;
            }
        }
        
        if(is_starting_pistol)
        {
            // Just add wonder weapon to second slot, keep starting pistol
            self giveWeapon(wonder_weapon.primary);
            self switchToWeapon(wonder_weapon.primary);
        }
        else
        {
            // Replace the non-starting weapon
            self takeWeapon(weapon_in_slot);
            self giveWeapon(wonder_weapon.primary);
            self switchToWeapon(wonder_weapon.primary);
        }
    }
    else if(weapon_slots.size == 2)
    {
        // Two weapon slots used - need to drop one
        weapon_to_replace = current_weapon;
        
        // If current weapon is starting pistol or knife, replace the first non-starting weapon
        if(is_current_starting || isSubStr(current_weapon, "knife") || isSubStr(current_weapon, "bowie"))
        {
            // Find first non-starting weapon to replace
            for(k = 0; k < weapon_slots.size; k++)
            {
                is_this_starting = false;
                for(j = 0; j < starting_pistols.size; j++)
                {
                    if(weapon_slots[k] == starting_pistols[j])
                    {
                        is_this_starting = true;
                        break;
                    }
                }
                
                if(!is_this_starting)
                {
                    weapon_to_replace = weapon_slots[k];
                    break;
                }
            }
        }
        
        // Drop weapon to ground (simulate weapon drop)
        self dropWeaponForReplacement(weapon_to_replace);
        
        // Replace with wonder weapon
        self takeWeapon(weapon_to_replace);
        self giveWeapon(wonder_weapon.primary);
        self switchToWeapon(wonder_weapon.primary);
    }
    
    // Give secondary weapon if it exists (like upgraded versions)
    if(isDefined(wonder_weapon.secondary))
    {
        self giveWeapon(wonder_weapon.secondary);
    }
    
    // Give ammo for wonder weapon
    if(isDefined(wonder_weapon.ammo))
    {
        self setWeaponAmmoClip(wonder_weapon.primary, wonder_weapon.ammo);
        self setWeaponAmmoStock(wonder_weapon.primary, wonder_weapon.ammo * 3);
    }
}

dropWeaponForReplacement(weapon)
{
    // Create a weapon drop effect at player's feet
    drop_origin = self.origin + (0, 0, 10);
    
    // Get weapon display name for the message
    weapon_name = getWeaponDisplayName(weapon);
    
    // Create a visual effect to simulate weapon drop
    if(isDefined(level._effect["powerup_grabbed"]))
    {
        playfx(level._effect["powerup_grabbed"], drop_origin);
    }
    
    // Play drop sound
    self playsound("zmb_powerup_grabbed");
    
    // Show message about dropped weapon
}

getWeaponDisplayName(weapon)
{
    // Convert weapon codename to display name
    display_names = [];
    display_names["m1911_zm"] = "M1911";
    display_names["mauser_zm"] = "Mauser C96";
    display_names["python_zm"] = "Python";
    display_names["m14_zm"] = "M14";
    display_names["ak74u_zm"] = "AK74u";
    display_names["mp5k_zm"] = "MP5K";
    display_names["olympia_zm"] = "Olympia";
    display_names["ray_gun_zm"] = "Ray Gun";
    display_names["raygun_mark2_zm"] = "Ray Gun Mark II";
    display_names["staff_water_zm"] = "Staff of Ice";
    display_names["staff_fire_zm"] = "Staff of Fire";
    display_names["staff_lightning_zm"] = "Staff of Lightning";
    display_names["staff_air_zm"] = "Staff of Wind";
    display_names["slowgun_zm"] = "Paralyzer";
    display_names["blundergat_zm"] = "Blundergat";
    display_names["slipgun_zm"] = "Sliquifier";
    
    if(isDefined(display_names[weapon]))
    {
        return display_names[weapon];
    }
    
    return weapon; // Fallback to codename
}

giveJetGun()
{
    self giveWeapon("m1911_zm");
    self giveWeapon("m14_zm");
    self switchToWeapon("m1911_zm");
    
    if(isDefined(level.zombie_include_equipment) && isDefined(level.zombie_include_equipment["jetgun_zm"]))
    {
        self maps\mp\zombies\_zm_equipment::equipment_give("jetgun_zm");
    }
    else if(isDefined(level.zombie_weapons) && isDefined(level.zombie_weapons["jetgun_zm"]))
    {
        self.current_equipment = "jetgun_zm";
        self.equipment_got = "jetgun_zm";
        self.jetgun_damage = 0;
        self.jetgun_overheat = 0;
        self.jetgun_enemies = [];
        self giveWeapon("jetgun_zm");
    }
    else
    {
        self giveWeapon("ray_gun_zm");
        self setWeaponAmmoClip("ray_gun_zm", 20);
        self setWeaponAmmoStock("ray_gun_zm", 60);
    }
}

getWonderWeaponForMap(mapname)
{
    wonder_weapon = spawnStruct();
    
    switch(mapname)
    {
        // Nuketown Zombies
        case "zm_nuked":
            wonder_weapon.name = "Ray Gun";
            wonder_weapon.primary = "ray_gun_zm";
            wonder_weapon.secondary = "ray_gun_upgraded_zm";
            wonder_weapon.ammo = 20;
            break;
            
        // Die Rise
        case "zm_highrise":
            wonder_weapon.name = "Sliquifier";
            wonder_weapon.primary = "slipgun_zm";
            wonder_weapon.secondary = "slipgun_upgraded_zm";
            wonder_weapon.ammo = 5;
            break;
            
        // Mob of the Dead
        case "zm_prison":
            wonder_weapon.name = "Blundergat";
            wonder_weapon.primary = "blundergat_zm";
            wonder_weapon.secondary = "blundergat_upgraded_zm";
            wonder_weapon.ammo = 6;
            break;
            
        // Buried
        case "zm_buried":
            wonder_weapon.name = "Paralyzer";
            wonder_weapon.primary = "slowgun_zm";
            wonder_weapon.ammo = 100;
            break;
            
        // Default fallback - Ray Gun
        default:
            wonder_weapon.name = "Ray Gun";
            wonder_weapon.primary = "ray_gun_zm";
            wonder_weapon.secondary = "ray_gun_upgraded_zm";
            wonder_weapon.ammo = 20;
            break;
    }
    
    return wonder_weapon;
}

getRandomOriginsWonderWeapon()
{
    pool = [];
    
    pool[0] = spawnStruct();
    pool[0].name = "Ray Gun";
    pool[0].primary = "ray_gun_zm";
    pool[0].secondary = "ray_gun_upgraded_zm";
    pool[0].ammo = 20;
    
    pool[1] = spawnStruct();
    pool[1].name = "Ray Gun Mark II";
    pool[1].primary = "raygun_mark2_zm";
    pool[1].ammo = 21;
    
    pool[2] = spawnStruct();
    pool[2].name = "Staff of Ice";
    pool[2].primary = "staff_water_zm";
    pool[2].secondary = "staff_water_upgraded_zm";
    pool[2].ammo = 9;
    
    pool[3] = spawnStruct();
    pool[3].name = "Staff of Fire";
    pool[3].primary = "staff_fire_zm";
    pool[3].secondary = "staff_fire_upgraded_zm";
    pool[3].ammo = 9;
    
    pool[4] = spawnStruct();
    pool[4].name = "Staff of Lightning";
    pool[4].primary = "staff_lightning_zm";
    pool[4].secondary = "staff_lightning_upgraded_zm";
    pool[4].ammo = 9;
    
    pool[5] = spawnStruct();
    pool[5].name = "Staff of Wind";
    pool[5].primary = "staff_air_zm";
    pool[5].secondary = "staff_air_upgraded_zm";
    pool[5].ammo = 9;
    
    return pool[randomint(pool.size)];
}

// Alternative function to give all staffs on Origins
giveAllStaffs()
{
    if(getDvar("mapname") != "zm_tomb")
    {
        self iprintln("^1This command only works on Origins!");
        return;
    }
    
    // Create fake wonder weapon struct for all staffs
    all_staffs = spawnStruct();
    all_staffs.name = "All Elemental Staffs";
    all_staffs.primary = "staff_fire_zm"; // Start with fire staff
    all_staffs.ammo = 9;
    
    // Use smart replacement for first staff
    self smartWeaponReplacement(all_staffs);
    
    // Give the other 3 staffs
    other_staffs = [];
    other_staffs[0] = "staff_water_zm";     // Ice Staff  
    other_staffs[1] = "staff_lightning_zm"; // Lightning Staff
    other_staffs[2] = "staff_air_zm";       // Wind Staff
    
    for(i = 0; i < other_staffs.size; i++)
    {
        self giveWeapon(other_staffs[i]);
        self setWeaponAmmoClip(other_staffs[i], 9);
        self setWeaponAmmoStock(other_staffs[i], 27);
    }
    
    self bo2_printViewerSent("All Staffs");
}

// Command for all staffs on Origins
init_allstaffs_command()
{
    level thread onPlayerConnect_allstaffs();
}

onPlayerConnect_allstaffs()
{
    level endon("game_ended");
    for(;;)
    {
        level waittill("connected", player);
        player thread allstaffs_command();
    }
}

allstaffs_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("allstaffs_notify", "allstaffs");
    
    for(;;)
    {
        self waittill("allstaffs_notify");
        self thread giveAllStaffs();
    }
}