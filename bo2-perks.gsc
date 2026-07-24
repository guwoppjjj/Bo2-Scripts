//==============================================================================
// BO2 Simple Cheat System - Perks Only
// Commands: giveallperks, clearperks, randomperk, takerandomperk
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;
#include maps\mp\zombies\_zm_perks;

init()
{
    // Precache custom perk shaders
    precacheshader("specialty_chugabud_zombies");
    precacheshader("specialty_electric_cherry_zombie");
    precacheShader("specialty_vulture_zombies");
    
    // Replace give_perk function
    replacefunc(maps\mp\zombies\_zm_perks::give_perk, ::give_perk_custom);
    
    level.bo2_giveAllPerks = ::do_giveallperks;
    level.bo2_clearPerks = ::do_clearperks;
    level.bo2_giveRandomPerk = ::do_giveRandomPerk;
    level.bo2_takeRandomPerk = ::do_takeRandomPerk;
    
    level thread onPlayerConnect();
}

onPlayerConnect()
{
    level endon("game_ended");
    for(;;)
    {
        level waittill("connected", player);
        player thread perks_registerCommands();
        player thread onPlayerSpawned();
    }
}

perks_registerCommands()
{
    self endon("disconnect");
    level endon("game_ended");

    if(isDefined(self.bo2_perk_commands_registered))
        return;

    self.bo2_perk_commands_registered = true;
    self thread setupCommands();
}

onPlayerSpawned()
{
    self endon("disconnect");
    level endon("game_ended");
    
    for(;;)
    {
        self waittill("spawned_player");
        
        if(!isDefined(self.initial_spawn))
        {
            self.initial_spawn = 1;
            self.perk_hud_array = [];
            self thread PlayerDownedWatcher();
            self thread AfterlifeWatcher();
            self thread requiem_showIntroSplash();
        }
    }
}

requiem_showIntroSplash()
{
    self endon("disconnect");

    if(isDefined(self.requiem_intro_done))
        return;

    self.requiem_intro_done = true;

    // Wait for spawn / fade-in to finish so HUD text actually draws
    wait 1.5;

    title_hud = newClientHudElem(self);
    title_hud.alignX = "center";
    title_hud.alignY = "middle";
    title_hud.horzAlign = "center";
    title_hud.vertAlign = "middle";
    title_hud.x = 0;
    title_hud.y = -24;
    title_hud.font = "objective";
    title_hud.fontScale = 3.2;
    title_hud.color = (0.65, 0, 1);
    title_hud.alpha = 0;
    title_hud.sort = 5000;
    title_hud.foreground = true;
    title_hud.archived = 0;
    title_hud.hidewheninmenu = false;
    title_hud setText("");

    credit_hud = newClientHudElem(self);
    credit_hud.alignX = "center";
    credit_hud.alignY = "middle";
    credit_hud.horzAlign = "center";
    credit_hud.vertAlign = "middle";
    credit_hud.x = 0;
    credit_hud.y = 18;
    credit_hud.font = "objective";
    credit_hud.fontScale = 2.0;
    credit_hud.color = (1, 1, 1);
    credit_hud.alpha = 0;
    credit_hud.sort = 5001;
    credit_hud.foreground = true;
    credit_hud.archived = 0;
    credit_hud.hidewheninmenu = false;
    credit_hud setText("");

    title_hud fadeOverTime(0.35);
    title_hud.alpha = 1;
    credit_hud fadeOverTime(0.35);
    credit_hud.alpha = 1;

    wait 5;

    title_hud fadeOverTime(1);
    title_hud.alpha = 0;
    credit_hud fadeOverTime(1);
    credit_hud.alpha = 0;

    wait 1.05;

    if(isDefined(title_hud))
        title_hud destroy();
    if(isDefined(credit_hud))
        credit_hud destroy();
}

setupCommands()
{
    self endon("disconnect");
    level endon("game_ended");
    
    // Initialize perk HUD array
    if(!isDefined(self.perk_hud_array))
        self.perk_hud_array = [];
    
    self thread giveallperks_listener();
    self thread clearperks_listener();
}

hideDefaultPerkHUD()
{
    // Removed - not needed with proper replacefunc
}

//==============================================================================
// PERK COMMANDS
//==============================================================================

giveallperks_listener()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("giveallperks_notify", "giveallperks");
    
    for(;;)
    {
        self waittill("giveallperks_notify");
        self thread do_giveallperks();
    }
}

clearperks_listener()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("clearperks_notify", "clearperks");
    
    for(;;)
    {
        self waittill("clearperks_notify");
        self thread do_clearperks();
    }
}

//==============================================================================
// COMMAND IMPLEMENTATIONS
//==============================================================================

do_giveallperks()
{
    all_perks = getAllAvailablePerks();
    
    // Initialize perk count if not defined
    if(!isDefined(self.num_perks))
        self.num_perks = 0;
    
    // Initialize perk HUD arrays
    if(!isDefined(self.perk_hud))
        self.perk_hud = [];
    if(!isDefined(self.perk_hud_array))
        self.perk_hud_array = [];
    
    for(i = 0; i < all_perks.size; i++)
    {
        perk = all_perks[i];
        
        if(self hasperk(perk))
            continue;
        
        self thread give_perk_custom(perk, false);
        wait 0.1;
    }
    
    wait 0.2;
    self recenterPerkHUD();
    
    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("All Perks");
    else
        self iprintln("^7Viewer sent ^6All Perks");
}

do_clearperks()
{
    all_perks = getAllAvailablePerks();
    
    perks_removed = 0;
    for(i = 0; i < all_perks.size; i++)
    {
        if(self hasperk(all_perks[i]))
        {
            // Properly unset the perk
            self UnSetPerk(all_perks[i]);
            
            // Use BO2's proper perk removal system - notify the perk to stop
            perk_str = all_perks[i] + "_stop";
            self notify(perk_str);
            perks_removed++;
        }
    }
    
    // Reset health to base (in case Juggernog was removed)
    self setmaxhealth(100);
    self.health = self.maxhealth;
    
    // Clear perk count
    if(isDefined(self.num_perks))
        self.num_perks = 0;
    
    // Fade out and destroy perk HUD
    if(isDefined(self.perk_hud))
    {
        foreach(hud in self.perk_hud)
        {
            if(isDefined(hud))
            {
                hud fadeOverTime(0.3);
                hud.alpha = 0;
            }
        }
        
        wait 0.3;
        
        foreach(hud in self.perk_hud)
        {
            if(isDefined(hud))
                hud destroy();
        }
        self.perk_hud = [];
    }
    
    if(isDefined(self.perk_hud_array))
    {
        self.perk_hud_array = [];
    }
    
    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Clear Perks");
    else
        self iprintln("^7Viewer sent ^6Clear Perks");
}

do_giveRandomPerk()
{
    all_perks = getAllAvailablePerks();
    available_perks = [];

    for(i = 0; i < all_perks.size; i++)
    {
        if(!self hasperk(all_perks[i]))
            available_perks[available_perks.size] = all_perks[i];
    }

    if(available_perks.size == 0)
    {
        self iprintln("^1You already have every perk!");
        return;
    }

    random_perk = available_perks[randomint(available_perks.size)];
    perk_name = getPerkDisplayName(random_perk);

    self thread give_perk_custom(random_perk, false);
    wait 0.15;
    self recenterPerkHUD();

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Random Perk: " + perk_name);
    else
        self iprintln("^7Viewer sent ^6Random Perk: ^2" + perk_name);
}

do_takeRandomPerk()
{
    all_perks = getAllAvailablePerks();
    owned_perks = [];

    for(i = 0; i < all_perks.size; i++)
    {
        if(self hasperk(all_perks[i]))
            owned_perks[owned_perks.size] = all_perks[i];
    }

    if(owned_perks.size == 0)
    {
        self iprintln("^1You have no perks to remove!");
        return;
    }

    random_perk = owned_perks[randomint(owned_perks.size)];
    perk_name = getPerkDisplayName(random_perk);

    self UnSetPerk(random_perk);
    self notify(random_perk + "_stop");

    if(random_perk == "specialty_armorvest")
    {
        self setmaxhealth(100);
        self.health = self.maxhealth;
    }

    if(random_perk == "specialty_scavenger")
        self.HasPerkSpecialtyTombstone = false;

    if(random_perk == "specialty_finalstand")
    {
        self.lives = 0;
        self.hasperkspecialtychugabud = 0;
    }

    if(random_perk == "specialty_grenadepulldeath")
        self notify("stop_electric_cherry_reload_attack");

    if(isDefined(self.num_perks) && self.num_perks > 0)
        self.num_perks--;

    if(isDefined(self.perk_hud) && isDefined(self.perk_hud[random_perk]))
    {
        self.perk_hud[random_perk] destroy();
        self.perk_hud[random_perk] = undefined;
    }

    rebuildPerkHudArray();
    self recenterPerkHUD();

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Take Perk: " + perk_name);
    else
        self iprintln("^7Viewer sent ^6Take Perk: ^1" + perk_name);
}

rebuildPerkHudArray()
{
    if(!isDefined(self.perk_hud))
        self.perk_hud = [];

    self.perk_hud_array = [];
    keys = getArrayKeys(self.perk_hud);

    for(i = 0; i < keys.size; i++)
    {
        if(isDefined(self.perk_hud[keys[i]]))
            self.perk_hud_array[self.perk_hud_array.size] = self.perk_hud[keys[i]];
    }
}

//==============================================================================
// HELPER FUNCTIONS
//==============================================================================

// True when zm_expanded (or zm_perks) has enabled cross-map perk flags on this match.
bo2_isZmExpandedActive()
{
    if(isDefined(level.zombiemode_using_marathon_perk) && level.zombiemode_using_marathon_perk)
        return true;

    if(isDefined(level.zombiemode_using_divetonuke_perk) && level.zombiemode_using_divetonuke_perk)
        return true;

    return false;
}

bo2_perksArrayAddUnique(perks, perk)
{
    if(!isDefined(perk) || perk == "")
        return;

    for(i = 0; i < perks.size; i++)
    {
        if(perks[i] == perk)
            return;
    }

    perks[perks.size] = perk;
}

clear_all_perk_hud()
{
    self endon("disconnect");
    
    // Use BO2's proper perk removal system
    all_perks = getAllAvailablePerks();
    
    for(i = 0; i < all_perks.size; i++)
    {
        self maps\mp\zombies\_zm_perks::perk_hud_destroy(all_perks[i]);
    }
}

getAllAvailablePerks()
{
    mapname = getDvar("mapname");
    all_perks = [];
    
    // ==========================
    // PHD FLOPPER & DEADSHOT - added by zm_expanded on ALL maps
    // ==========================
    all_perks[all_perks.size] = "specialty_flakjacket";             // PhD Flopper (zm_expanded adds to all maps)
    all_perks[all_perks.size] = "specialty_deadshot";               // Deadshot Daiquiri (zm_expanded adds to all maps)
    
    // ==========================
    // MAP-SPECIFIC VANILLA PERKS
    // ==========================
    
    if(mapname == "zm_transit" || mapname == "zm_town")
    {
        // TranZit / Town: Juggernog, Quick Revive, Speed Cola, Double Tap, Stamin-Up, Tombstone
        all_perks[all_perks.size] = "specialty_armorvest";          // Juggernog
        all_perks[all_perks.size] = "specialty_quickrevive";        // Quick Revive
        all_perks[all_perks.size] = "specialty_fastreload";         // Speed Cola
        all_perks[all_perks.size] = "specialty_rof";                // Double Tap
        all_perks[all_perks.size] = "specialty_longersprint";       // Stamin-Up
        all_perks[all_perks.size] = "specialty_scavenger";          // Tombstone
    }
    else if(mapname == "zm_farm")
    {
        // Farm: Juggernog, Speed Cola, Double Tap, Stamin-Up, Tombstone (no Quick Revive)
        all_perks[all_perks.size] = "specialty_armorvest";          // Juggernog
        all_perks[all_perks.size] = "specialty_fastreload";         // Speed Cola
        all_perks[all_perks.size] = "specialty_rof";                // Double Tap
        all_perks[all_perks.size] = "specialty_longersprint";       // Stamin-Up
        all_perks[all_perks.size] = "specialty_scavenger";          // Tombstone
    }
    else if(mapname == "zm_bus_depot")
    {
        // Bus Depot: Juggernog, Quick Revive, Speed Cola, Double Tap, Stamin-Up (no Tombstone)
        all_perks[all_perks.size] = "specialty_armorvest";          // Juggernog
        all_perks[all_perks.size] = "specialty_quickrevive";        // Quick Revive
        all_perks[all_perks.size] = "specialty_fastreload";         // Speed Cola
        all_perks[all_perks.size] = "specialty_rof";                // Double Tap
        all_perks[all_perks.size] = "specialty_longersprint";       // Stamin-Up
    }
    else if(mapname == "zm_nuked")
    {
        // Nuketown: Juggernog, Quick Revive, Speed Cola, Double Tap, Stamin-Up
        all_perks[all_perks.size] = "specialty_armorvest";          // Juggernog
        all_perks[all_perks.size] = "specialty_quickrevive";        // Quick Revive
        all_perks[all_perks.size] = "specialty_fastreload";         // Speed Cola
        all_perks[all_perks.size] = "specialty_rof";                // Double Tap
        all_perks[all_perks.size] = "specialty_longersprint";       // Stamin-Up
    }
    else if(mapname == "zm_highrise")
    {
        // Die Rise: Juggernog, Quick Revive, Speed Cola, Double Tap, Stamin-Up, Mule Kick, Who's Who
        all_perks[all_perks.size] = "specialty_armorvest";          // Juggernog
        all_perks[all_perks.size] = "specialty_quickrevive";        // Quick Revive
        all_perks[all_perks.size] = "specialty_fastreload";         // Speed Cola
        all_perks[all_perks.size] = "specialty_rof";                // Double Tap
        all_perks[all_perks.size] = "specialty_longersprint";       // Stamin-Up
        all_perks[all_perks.size] = "specialty_additionalprimaryweapon"; // Mule Kick
        all_perks[all_perks.size] = "specialty_finalstand";         // Who's Who
    }
    else if(mapname == "zm_prison")
    {
        // Mob of the Dead: Juggernog, Speed Cola, Double Tap, Electric Cherry, Mule Kick
        // No Quick Revive (not on map), No Stamin-Up (not on map)
        // Deadshot is vanilla on MOTD so already added above via zm_expanded block
        all_perks[all_perks.size] = "specialty_armorvest";          // Juggernog
        all_perks[all_perks.size] = "specialty_fastreload";         // Speed Cola
        all_perks[all_perks.size] = "specialty_rof";                // Double Tap
        all_perks[all_perks.size] = "specialty_grenadepulldeath";   // Electric Cherry (vanilla on MOTD)
        all_perks[all_perks.size] = "specialty_additionalprimaryweapon"; // Mule Kick
    }
    else if(mapname == "zm_buried")
    {
        // Buried: Juggernog, Quick Revive, Speed Cola, Double Tap, Stamin-Up, Mule Kick, Vulture Aid
        all_perks[all_perks.size] = "specialty_armorvest";          // Juggernog
        all_perks[all_perks.size] = "specialty_quickrevive";        // Quick Revive
        all_perks[all_perks.size] = "specialty_fastreload";         // Speed Cola
        all_perks[all_perks.size] = "specialty_rof";                // Double Tap
        all_perks[all_perks.size] = "specialty_longersprint";       // Stamin-Up
        all_perks[all_perks.size] = "specialty_additionalprimaryweapon"; // Mule Kick
        all_perks[all_perks.size] = "specialty_nomotionsensor";     // Vulture Aid (ONLY on Buried)
    }
    else if(mapname == "zm_tomb")
    {
        // Origins: Juggernog, Quick Revive, Speed Cola, Double Tap, Stamin-Up, Mule Kick
        all_perks[all_perks.size] = "specialty_armorvest";          // Juggernog
        all_perks[all_perks.size] = "specialty_quickrevive";        // Quick Revive
        all_perks[all_perks.size] = "specialty_fastreload";         // Speed Cola
        all_perks[all_perks.size] = "specialty_rof";                // Double Tap
        all_perks[all_perks.size] = "specialty_longersprint";       // Stamin-Up
        all_perks[all_perks.size] = "specialty_additionalprimaryweapon"; // Mule Kick
    }
    else
    {
        // Fallback for any unknown map - give core perks only
        all_perks[all_perks.size] = "specialty_armorvest";          // Juggernog
        all_perks[all_perks.size] = "specialty_quickrevive";        // Quick Revive
        all_perks[all_perks.size] = "specialty_fastreload";         // Speed Cola
        all_perks[all_perks.size] = "specialty_rof";                // Double Tap
        all_perks[all_perks.size] = "specialty_longersprint";       // Stamin-Up
    }

    // zm_expanded: Stamin-Up + Electric Cherry on every map it supports (e.g. MOTD gets Stamin-Up, Buried gets Electric Cherry)
    if(bo2_isZmExpandedActive())
    {
        bo2_perksArrayAddUnique(all_perks, "specialty_longersprint");
        bo2_perksArrayAddUnique(all_perks, "specialty_grenadepulldeath");
    }

    return all_perks;
}

getPerkDisplayName(perk)
{
    switch(perk)
    {
        // Vanilla BO2 perks
        case "specialty_armorvest":
            return "Juggernog";
        case "specialty_quickrevive":
            return "Quick Revive";
        case "specialty_fastreload":
            return "Speed Cola";
        case "specialty_rof":
            return "Double Tap Root Beer 2.0";
        case "specialty_longersprint":
            return "Stamin-Up";
        case "specialty_flakjacket":
            return "PhD Flopper";
        case "specialty_deadshot":
            return "Deadshot Daiquiri";
        case "specialty_additionalprimaryweapon":
            return "Mule Kick";
        case "specialty_scavenger":
            return "Tombstone Soda";
        case "specialty_grenadepulldeath":
            return "Electric Cherry";
        case "specialty_nomotionsensor":
            return "Vulture Aid";
        case "specialty_finalstand":
            return "Who's Who";
        // ZM Expanded custom perks
        case "PHD_FLOPPER":
            return "PhD Flopper (Custom)";
        case "MULE":
            return "Mule Kick (Custom)";
        case "Downers_Delight":
            return "Downer's Delight";
        case "Dying_Wish":
            return "Dying Wish";
        case "Ammo_Regen":
            return "Ammo Regen";
        case "Bloodthirst":
            return "Bloodthirst";
        case "Burn_Heart":
            return "Burn Heart";
        case "Guarding_Strike":
            return "Guarding Strike";
        case "Executioners_Edge":
            return "Executioner's Edge";
        case "Headshot_Mayhem":
            return "Headshot Mayhem";
        case "THUNDER_WALL":
            return "Thunder Wall";
        case "Rampage":
            return "Rampage";
        default:
            return perk;
    }
}


perk_hud_create(perk)
{
    if(!isDefined(self.perk_hud))
        self.perk_hud = [];
    if(!isDefined(self.perk_hud_array))
        self.perk_hud_array = [];

    shader = "";
    switch(perk)
    {
        case "specialty_armorvest":               shader = "specialty_juggernaut_zombies"; break;
        case "specialty_quickrevive":             shader = "specialty_quickrevive_zombies"; break;
        case "specialty_fastreload":              shader = "specialty_fastreload_zombies"; break;
        case "specialty_rof":                     shader = "specialty_doubletap_zombies"; break;
        case "specialty_longersprint":            shader = "specialty_marathon_zombies"; break;
        case "specialty_flakjacket":              shader = "specialty_divetonuke_zombies"; break;
        case "specialty_deadshot":                shader = "specialty_ads_zombies"; break;
        case "specialty_additionalprimaryweapon": shader = "specialty_additionalprimaryweapon_zombies"; break;
        case "specialty_scavenger":               shader = "specialty_tombstone_zombies"; break;
        case "specialty_finalstand":              shader = "specialty_chugabud_zombies"; break;
        case "specialty_nomotionsensor":          shader = "specialty_vulture_zombies"; break;
        case "specialty_grenadepulldeath":        shader = "specialty_electric_cherry_zombie"; break;
    }

    if(shader == "")
        return;

    if(isDefined(self.perk_hud[perk]))
        return;

    hud = newclienthudelem(self);
    hud.foreground     = true;
    hud.sort           = 1;
    hud.hidewheninmenu = true;
    hud.alignX         = "center";
    hud.alignY         = "top";
    hud.horzAlign      = "user_center";
    hud.vertAlign      = "user_top";
    hud.y              = 10;
    hud.alpha          = 1;
    hud.archived       = 0;
    hud setShader(shader, 24, 24);

    self.perk_hud[perk] = hud;

    // Rebuild perk_hud_array from scratch using only live icons — this removes
    // any undefined holes left by previously destroyed entries
    self.perk_hud_array = [];
    keys = getArrayKeys(self.perk_hud);
    for(i = 0; i < keys.size; i++)
    {
        if(isDefined(self.perk_hud[keys[i]]))
            self.perk_hud_array[self.perk_hud_array.size] = self.perk_hud[keys[i]];
    }

    // Reposition all live icons tightly with no gaps
    count   = self.perk_hud_array.size;
    total_w = (count * 24) + ((count - 1) * 4);
    start_x = -(total_w / 2) + 12;

    for(i = 0; i < count; i++)
    {
        if(isDefined(self.perk_hud_array[i]))
            self.perk_hud_array[i].x = start_x + (i * 28);
    }
}

recenterPerkHUD()
{
    if(!isDefined(self.perk_hud_array))
        return;

    count = self.perk_hud_array.size;
    if(count == 0)
        return;

    total_width = (count * 24) + ((count - 1) * 4);
    start_x = -(total_width / 2) + 12;

    for(i = 0; i < count; i++)
    {
        if(isDefined(self.perk_hud_array[i]))
            self.perk_hud_array[i].x = start_x + (i * 28);
    }
}

give_perk_custom(perk, bought)
{
    self SetPerk(perk);
    self.num_perks++;
    
    if(is_true(bought))
    {
        self maps\mp\zombies\_zm_audio::playerExert("burp");
        self delay_thread(1.5, maps\mp\zombies\_zm_audio::perk_vox, perk);
        self setblur(4, 0.1);
        wait 0.1;
        self setblur(0, 0.1);
        self notify("perk_bought", perk);
    }
    
    if(perk == "specialty_armorvest")
    {
        self.preMaxHealth = self.maxhealth;
        self SetMaxHealth(level.zombie_vars["zombie_perk_juggernaut_health"]);
    }
    
    if(perk == "specialty_scavenger")
    {
        self.HasPerkSpecialtyTombstone = true;
    }
    
    if(perk == "specialty_grenadepulldeath")
    {
        // Only run electric cherry's reload attack thread if the perk is actually
        // registered on this map. On maps without it, _zm_perk_electric_cherry
        // is not loaded and calling it directly will silently fail or crash.
        if(isDefined(level.zombie_vars) && isDefined(level.zombie_vars["zombie_perk_electric_cherry_active"]))
        {
            self thread maps\mp\zombies\_zm_perk_electric_cherry::electric_cherry_reload_attack();
        }
        else if(isDefined(level._custom_perks) && isDefined(level._custom_perks["specialty_grenadepulldeath"]))
        {
            self thread maps\mp\zombies\_zm_perk_electric_cherry::electric_cherry_reload_attack();
        }
        else if(bo2_isZmExpandedActive())
        {
            if(!isDefined(level.zombie_vars))
                level.zombie_vars = [];

            level.zombie_vars["zombie_perk_electric_cherry_active"] = 1;
            self thread maps\mp\zombies\_zm_perk_electric_cherry::electric_cherry_reload_attack();
        }
    }
    
    if(perk == "specialty_finalstand")
    {
        self.lives = 1;
        self.hasperkspecialtychugabud = 1;
        self notify("perk_chugabud_activated");
    }
    
    // Handle Quick Revive for solo
    players = get_players();
    if(players.size == 1 && perk == "specialty_quickrevive")
    {
        self.lives = 1;
        
        if(!isDefined(level.solo_lives_given))
            level.solo_lives_given = 0;
        
        level.solo_lives_given++;
        
        if(level.solo_lives_given >= 3)
            flag_set("solo_revive");
    }
    
    if(isDefined(level._custom_perks[perk]) && isDefined(level._custom_perks[perk].player_thread_give))
    {
        self thread [[level._custom_perks[perk].player_thread_give]]();
    }
    
    self maps\mp\zombies\_zm_stats::increment_client_stat("perks_drank");
    self maps\mp\zombies\_zm_stats::increment_client_stat(perk + "_drank");
    self maps\mp\zombies\_zm_stats::increment_player_stat(perk + "_drank");
    self maps\mp\zombies\_zm_stats::increment_player_stat("perks_drank");
    
    if(!isDefined(self.perk_history))
    {
        self.perk_history = [];
    }
    self.perk_history = add_to_array(self.perk_history, perk, false);
    self notify("perk_acquired");
    
    // Remove vanilla perk icon so we don't get a duplicate grey slot
    self maps\mp\zombies\_zm_perks::perk_hud_destroy(perk);
    
    // Only create HUD if it doesn't already exist for this perk
    if(!isDefined(self.perk_hud) || !isDefined(self.perk_hud[perk]))
    {
        self perk_hud_create(perk);
    }
    
    self thread maps\mp\zombies\_zm_perks::perk_think(perk);
}

PlayerDownedWatcher()
{
    level endon("game_ended");
    self endon("disconnect");
    
    while(1)
    {
        self waittill("player_downed");
        
        // Destroy perk HUD using the same method as the game
        if(isDefined(self.perk_hud))
        {
            keys = getArrayKeys(self.perk_hud);
            for(i = 0; i < keys.size; i++)
            {
                if(isDefined(self.perk_hud[keys[i]]))
                {
                    self.perk_hud[keys[i]] destroy();
                    self.perk_hud[keys[i]] = undefined;
                }
            }
        }
        
        // Clear arrays
        self.perk_hud = [];
        self.perk_hud_array = [];
        
        self notify("stop_electric_cherry_reload_attack");
    }
}

AfterlifeWatcher()
{
    level endon("game_ended");
    self endon("disconnect");
    
    // Only run on Mob of the Dead
    mapname = getDvar("mapname");
    if(mapname != "zm_prison")
        return;
    
    while(1)
    {
        // Wait for fake_death (going down on Mob triggers afterlife)
        self waittill("fake_death");
        
        // Remove ALL possible perks, not just from the list
        all_possible_perks = [];
        all_possible_perks[all_possible_perks.size] = "specialty_armorvest";
        all_possible_perks[all_possible_perks.size] = "specialty_fastreload";
        all_possible_perks[all_possible_perks.size] = "specialty_rof";
        all_possible_perks[all_possible_perks.size] = "specialty_quickrevive";
        all_possible_perks[all_possible_perks.size] = "specialty_longersprint";
        all_possible_perks[all_possible_perks.size] = "specialty_flakjacket";
        all_possible_perks[all_possible_perks.size] = "specialty_deadshot";
        all_possible_perks[all_possible_perks.size] = "specialty_additionalprimaryweapon";
        all_possible_perks[all_possible_perks.size] = "specialty_scavenger";
        all_possible_perks[all_possible_perks.size] = "specialty_finalstand";
        all_possible_perks[all_possible_perks.size] = "specialty_grenadepulldeath";
        all_possible_perks[all_possible_perks.size] = "specialty_nomotionsensor";
        
        for(i = 0; i < all_possible_perks.size; i++)
        {
            if(self hasperk(all_possible_perks[i]))
            {
                self UnSetPerk(all_possible_perks[i]);
                perk_str = all_possible_perks[i] + "_stop";
                self notify(perk_str);
            }
        }
        
        // Reset health
        self setmaxhealth(100);
        self.health = self.maxhealth;
        
        // Clear perk count
        if(isDefined(self.num_perks))
            self.num_perks = 0;
        
        // DESTROY ALL HUD - both from array and associative array
        if(isDefined(self.perk_hud_array))
        {
            for(i = 0; i < self.perk_hud_array.size; i++)
            {
                if(isDefined(self.perk_hud_array[i]))
                {
                    self.perk_hud_array[i] destroy();
                    self.perk_hud_array[i] = undefined;
                }
            }
        }
        
        if(isDefined(self.perk_hud))
        {
            keys = getArrayKeys(self.perk_hud);
            for(i = 0; i < keys.size; i++)
            {
                if(isDefined(self.perk_hud[keys[i]]))
                {
                    self.perk_hud[keys[i]] destroy();
                    self.perk_hud[keys[i]] = undefined;
                }
            }
        }
        
        // Clear the arrays completely
        self.perk_hud = [];
        self.perk_hud_array = [];
        
        // Clear perk history to prevent restoration
        if(isDefined(self.perk_history))
            self.perk_history = [];
        
        // Thread a separate watcher for post-revive cleanup
        self thread AfterlifeReviveCleanup();
    }
}

AfterlifeReviveCleanup()
{
    self endon("disconnect");
    self endon("fake_death");
    
    // Wait for spawned_player (when reviving from afterlife)
    self waittill("spawned_player");
    
    // Wait a moment for spawn to complete
    wait 0.5;
    
    // Just call the clear perks function
    self thread do_clearperks();
}
