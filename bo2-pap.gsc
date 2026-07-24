//==============================================================================
// BO2 - Pack-a-Punch Powerup Drop Command
// Usage: bind key "pap" in console
// Spawns a Pack-a-Punch pickup (map-correct model — MOTD/Origins differ from Transit)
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
        player.bo2_weapon_event_block_pap = false;
        player.weapon_roulette_active = false;
        player thread pap_command();
    }
}

pap_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("pap_notify", "pap");
    
    for(;;)
    {
        self waittill("pap_notify");
        self thread spawnPapPowerup();
    }
}

spawnPapPowerup()
{
    if(isDefined(level.bo2_isPapBlockedForPlayer) && [[level.bo2_isPapBlockedForPlayer]](self))
    {
        self iprintln("^1Pack-a-Punch ^7not available right now!");
        return;
    }

    // Calculate spawn position in front of player
    forward = anglestoforward(self.angles);
    spawn_pos = self.origin + (forward * 100); // 100 units in front
    spawn_pos = spawn_pos + (0, 0, 60); // 60 units above ground (higher spawn)
    
    // Spawn the powerup
    powerup = spawn("script_model", spawn_pos);
    if(!isDefined(powerup))
    {
        self iprintln("^1Error: Failed to spawn Pack-a-Punch powerup!");
        return;
    }
    
    // Set powerup properties (model must exist on this map's fastfile)
    powerup.powerup_name = "pack_a_punch";
    pap_applyPowerupModel(powerup);
    
    // Add powerup behavior and effects
    powerup thread powerup_physics();
    powerup thread powerup_timeout();
    powerup thread powerup_pickup_trigger();
    powerup thread powerup_effects();
    
    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Pack-a-Punch");
    else
        self iprintln("^7Viewer sent ^6Pack-a-Punch");
}

powerup_physics()
{
    self endon("powerup_grabbed");
    self endon("powerup_timedout");
    
    // Simple drop physics
    ground_pos = self.origin + (0, 0, -100);
    ground_trace = bulletTrace(self.origin, ground_pos, false, undefined);
    
    if(isDefined(ground_trace["position"]))
    {
        final_pos = ground_trace["position"] + (0, 0, 25);
        self moveto(final_pos, 0.5);
    }
    
    // Floating animation
    wait 0.5;
    
    for(;;)
    {
        self moveto(self.origin + (0, 0, 10), 1.0);
        wait 1.0;
        self moveto(self.origin + (0, 0, -10), 1.0);
        wait 1.0;
    }
}

powerup_effects()
{
    self endon("powerup_grabbed");
    self endon("powerup_timedout");
    
    // Add powerup glow effect
    if(isDefined(level._effect["powerup_on"]))
    {
        playfxontag(level._effect["powerup_on"], self, "tag_origin");
    }
    
    // Play powerup spawn sound
    self playloopsound("zmb_spawn_powerup_loop");
    
    // Rotate the PAP machine slowly
    for(;;)
    {
        self rotateyaw(360, 4.0);
        wait 4.0;
    }
}

powerup_timeout()
{
    self endon("powerup_grabbed");
    
    wait 30.0; // 30 second timeout
    
    self notify("powerup_timedout");
    
    if(isDefined(self))
        self delete();
}

powerup_pickup_trigger()
{
    self endon("powerup_timedout");
    
    for(;;)
    {
        players = get_players();
        
        for(i = 0; i < players.size; i++)
        {
            player = players[i];
            if(!isDefined(player) || !isAlive(player))
                continue;
                
            dist = distance(self.origin, player.origin);
            if(dist < 64) // Pickup distance
            {
                if(isDefined(level.bo2_isPapBlockedForPlayer) && [[level.bo2_isPapBlockedForPlayer]](player))
                {
                    if(!isDefined(player.bo2_pap_block_msg_time) || getTime() - player.bo2_pap_block_msg_time > 2000)
                    {
                        player iprintln("^1Pack-a-Punch ^7not available right now!");
                        player.bo2_pap_block_msg_time = getTime();
                    }

                    continue;
                }

                self notify("powerup_grabbed");
                
                // Play powerup grab effects
                if(isDefined(level._effect["powerup_grabbed"]))
                {
                    playfx(level._effect["powerup_grabbed"], self.origin);
                }
                if(isDefined(level._effect["powerup_grabbed_wave"]))
                {
                    playfx(level._effect["powerup_grabbed_wave"], self.origin);
                }
                
                // Play grab sound
                playsoundatposition("zmb_powerup_grabbed", self.origin);
                
                // Apply Pack-a-Punch effect
                self thread apply_pap_effect(player);
                
                if(isDefined(self))
                    self delete();
                return;
            }
        }
        
        wait 0.1;
    }
}

// Prefer a PaP model already used on this map; fall back to known per-map assets.
pap_getPowerupModelForMap()
{
    mapname = getDvar("mapname");

    found = pap_findMapPapModel();
    if(isDefined(found))
        return found;

    if(mapname == "zm_tomb")
        return "p6_zm_tm_packapunch";

    if(mapname == "zm_prison")
        return "p6_zm_al_vending_pap_on";

    // Transit, Nuketown, Die Rise, Buried — buildable PaP table
    if(mapname == "zm_transit" || mapname == "zm_nuked" || mapname == "zm_highrise" || mapname == "zm_buried")
        return "p6_anim_zm_buildable_pap_on";

    return "p6_anim_zm_buildable_pap_on";
}

pap_findMapPapModel()
{
    targetnames = [];
    targetnames[targetnames.size] = "vending_packapunch";
    targetnames[targetnames.size] = "pack_a_punch";

    for(i = 0; i < targetnames.size; i++)
    {
        ents = getentarray(targetnames[i], "targetname");

        for(j = 0; j < ents.size; j++)
        {
            model = pap_entityModel(ents[j]);
            if(isDefined(model))
                return model;
        }
    }

    ents = getentarray("pack_a_punch", "script_noteworthy");
    for(i = 0; i < ents.size; i++)
    {
        model = pap_entityModel(ents[i]);
        if(isDefined(model))
            return model;
    }

    models = getentarray("script_model", "classname");
    for(i = 0; i < models.size; i++)
    {
        ent = models[i];
        if(!isDefined(ent.model))
            continue;

        model = tolower(ent.model);

        if(isSubStr(model, "packapunch") || isSubStr(model, "pack_a_punch") || isSubStr(model, "_pap") || isSubStr(model, "buildable_pap"))
            return ent.model;
    }

    return undefined;
}

pap_entityModel(ent)
{
    if(!isDefined(ent))
        return undefined;

    if(isDefined(ent.model) && ent.model != "")
        return ent.model;

    if(isDefined(ent.zbarrier) && isDefined(ent.zbarrier.model) && ent.zbarrier.model != "")
        return ent.zbarrier.model;

    return undefined;
}

pap_applyPowerupModel(powerup)
{
    model = pap_getPowerupModelForMap();
    powerup setmodel(model);
}

apply_pap_effect(player)
{
    if(isDefined(level.bo2_isPapBlockedForPlayer) && [[level.bo2_isPapBlockedForPlayer]](player))
    {
        player iprintln("^1Pack-a-Punch ^7not available right now!");
        return;
    }

    current_weapon = player getcurrentweapon();
    
    if(!isDefined(current_weapon) || current_weapon == "none" || current_weapon == "knife_zm")
    {
        player iprintln("^1Pack-a-Punch: No valid weapon found!");
        return;
    }
    
    // Check if weapon is already upgraded using BO2 function
    if(player maps\mp\zombies\_zm_weapons::is_weapon_upgraded(current_weapon))
    {
        player maps\mp\zombies\_zm_score::add_to_player_score(500);

        if(isDefined(level.bo2_viewerSentChat))
            player [[level.bo2_viewerSentChat]]("Pack-a-Punch");
        else
            player iprintln("^7Viewer sent ^6Pack-a-Punch");
        return;
    }
    
    // Check if upgrade exists using BO2 weapon system
    if(!isDefined(level.zombie_weapons[current_weapon]) || !isDefined(level.zombie_weapons[current_weapon].upgrade_name))
    {
        player iprintln("^1Pack-a-Punch: No upgrade available for this weapon!");
        return;
    }
    
    upgrade_weapon = level.zombie_weapons[current_weapon].upgrade_name;
    
    // Upgrade the weapon using BO2 functions
    player takeweapon(current_weapon);
    player playsound("zmb_perks_packa_upgrade");
    player giveweapon(upgrade_weapon, 0, player maps\mp\zombies\_zm_weapons::get_pack_a_punch_weapon_options(upgrade_weapon));
    player givestartammo(upgrade_weapon);
    player switchtoweapon(upgrade_weapon);
    
    if(isDefined(level.bo2_viewerSentChat))
        player [[level.bo2_viewerSentChat]]("Pack-a-Punch");
    else
        player iprintln("^7Viewer sent ^6Pack-a-Punch");
}