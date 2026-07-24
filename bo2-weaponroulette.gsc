//==============================================================================
// BO2 - Weapon Roulette (30s)
// Usage: bind F10 "weaponroulette"  |  exec tt.cfg  (do NOT use W — move forward)
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

// Duration: 120 seconds — 12 weapon swaps every 10s (original wheel)

init()
{
    if(!isDefined(level.bo2_isPapBlockedForPlayer))
        level.bo2_isPapBlockedForPlayer = ::wr_isPapBlockedForPlayer;

    level.bo2_weaponRouletteRestore = ::wr_restoreOriginalWeapons;
    level thread onPlayerConnect();
}

wr_isPapBlockedForPlayer(player)
{
    if(!isDefined(player))
        return false;

    // Only block while roulette is actually running — not from stale saved weapon lists
    if(isDefined(player.weapon_roulette_active) && player.weapon_roulette_active)
        return true;

    if(isDefined(player.bo2_weapon_event_block_pap) && player.bo2_weapon_event_block_pap)
        return true;

    return false;
}

wr_clearRouletteState(player)
{
    if(!isDefined(player))
        return;

    player.weapon_roulette_active = false;
    player.bo2_weapon_event_block_pap = false;
    player.original_weapons = undefined;
    player.original_clip_ammo = undefined;
    player.original_stock_ammo = undefined;
    player.original_current_weapon = undefined;
}

onPlayerConnect()
{
    level endon("game_ended");
    for(;;)
    {
        level waittill("connected", player);
        wr_clearRouletteState(player);
        player thread weaponroulette_command();
        player thread weaponroulette_death_cleanup();
    }
}

weaponroulette_death_cleanup()
{
    self endon("disconnect");

    for(;;)
    {
        self waittill("death");
        self wr_weaponRoulette_end();
    }
}

wr_weaponRoulette_end()
{
    was_active = isDefined(self.weapon_roulette_active) && self.weapon_roulette_active;

    self.weapon_roulette_active = false;
    self.weapon_roulette_running_session = undefined;
    self notify("stop_weaponroulette");

    if(isDefined(self.original_weapons))
        self wr_restoreOriginalWeapons();
    else
        wr_clearRouletteState(self);

    if(was_active && isDefined(level.bo2_endEventBanner))
        self [[level.bo2_endEventBanner]]("Weapon Roulette");
}

weaponroulette_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("weaponroulette_notify", "weaponroulette");

    for(;;)
    {
        self waittill("weaponroulette_notify");
        if(isDefined(level.bo2_viewerSentChat))
            self [[level.bo2_viewerSentChat]]("Weapon Roulette");
        else
            self iprintln("^7Viewer sent ^1Weapon Roulette");
        self wr_weaponRoulette_end();
        wait 0.05;
        self thread wr_weaponRoulette();
    }
}

wr_weaponRoulette()
{
    self endon("disconnect");
    self endon("death");

    session = randomint(999999);
    self.weapon_roulette_running_session = session;
    self.weapon_roulette_active = true;
    self.bo2_weapon_event_block_pap = true;
    self wr_storeOriginalWeapons();

    if(isDefined(level.bo2_addEventBanner))
        self [[level.bo2_addEventBanner]]("Weapon Roulette", "Weapon Roulette", 120, false);

    weapon_pool = wr_getWeaponPool();

    for(i = 0; i < 12; i++)
    {
        if(!isDefined(self.weapon_roulette_running_session) || self.weapon_roulette_running_session != session)
            return;

        if(!self.weapon_roulette_active || !isAlive(self))
            break;

        random_weapon = weapon_pool[randomint(weapon_pool.size)];
        self wr_giveWeapon(random_weapon);
        self playLocalSound("zmb_powerup_grabbed");

        for(waited = 0; waited < 10; waited++)
        {
            if(!isDefined(self.weapon_roulette_running_session) || self.weapon_roulette_running_session != session)
                return;

            if(!self.weapon_roulette_active)
                break;

            wait 1;
        }
    }

    if(!isDefined(self.weapon_roulette_running_session) || self.weapon_roulette_running_session != session)
        return;

    self wr_weaponRoulette_end();
}

wr_isKeepWeapon(weapon)
{
    if(!isDefined(weapon) || weapon == "none")
        return true;

    if(weapon == "knife_zm" || weapon == "bowie_knife_zm" || weapon == "tazer_knuckles_zm")
        return true;

    if(isSubStr(weapon, "equip_") || isSubStr(weapon, "cymbal_") || isSubStr(weapon, "claymore_"))
        return true;

    return false;
}

wr_getWeaponPool()
{
    base_pool = [];
    base_pool[0] = "m1911_zm";
    base_pool[1] = "python_zm";
    base_pool[2] = "judge_zm";
    base_pool[3] = "kard_zm";
    base_pool[4] = "fiveseven_zm";
    base_pool[5] = "beretta93r_zm";
    base_pool[6] = "ak74u_zm";
    base_pool[7] = "mp5k_zm";
    base_pool[8] = "qcw05_zm";
    base_pool[9] = "870mcs_zm";
    base_pool[10] = "rottweil72_zm";
    base_pool[11] = "saiga12_zm";
    base_pool[12] = "srm1216_zm";
    base_pool[13] = "m14_zm";
    base_pool[14] = "saritch_zm";
    base_pool[15] = "m16_zm";
    base_pool[16] = "type95_zm";
    base_pool[17] = "tar21_zm";
    base_pool[18] = "galil_zm";
    base_pool[19] = "fnfal_zm";
    base_pool[20] = "dsr50_zm";
    base_pool[21] = "barrett_zm";
    base_pool[22] = "rpd_zm";
    base_pool[23] = "hamr_zm";

    valid_pool = [];

    for(i = 0; i < base_pool.size; i++)
    {
        weapon = base_pool[i];

        if(isDefined(level.zombie_weapons) && isDefined(level.zombie_weapons[weapon]))
            valid_pool[valid_pool.size] = weapon;
    }

    if(valid_pool.size == 0)
        valid_pool[0] = "m1911_zm";

    return valid_pool;
}

wr_storeOriginalWeapons()
{
    self.original_weapons = [];
    self.original_clip_ammo = [];
    self.original_stock_ammo = [];

    weapons = self getweaponslist();

    for(i = 0; i < weapons.size; i++)
    {
        weapon = weapons[i];

        if(self wr_isKeepWeapon(weapon))
            continue;

        self.original_weapons[self.original_weapons.size] = weapon;
        self.original_clip_ammo[weapon] = self getweaponammoclip(weapon);
        self.original_stock_ammo[weapon] = self getweaponammostock(weapon);
    }

    self.original_current_weapon = self getcurrentweapon();
}

wr_giveWeapon(weapon)
{
    if(!isDefined(weapon))
        return;

    if(isDefined(level.zombie_weapons) && !isDefined(level.zombie_weapons[weapon]))
        return;

    clip = weaponclipsize(weapon);
    stock = weaponmaxammo(weapon);

    self wr_stripRouletteWeapons();

    self giveweapon(weapon);

    if(clip > 0)
        self setweaponammoclip(weapon, clip);
    if(stock > 0)
        self setweaponammostock(weapon, stock);

    self switchtoweapon(weapon);
}

wr_stripRouletteWeapons()
{
    weapons = self getweaponslist();

    for(i = 0; i < weapons.size; i++)
    {
        weapon = weapons[i];

        if(self wr_isKeepWeapon(weapon))
            continue;

        self takeweapon(weapon);
    }
}

wr_restoreOriginalWeapons()
{
    if(!isDefined(self.original_weapons) || self.original_weapons.size == 0)
    {
        wr_clearRouletteState(self);
        return;
    }

    self wr_stripRouletteWeapons();

    for(i = 0; i < self.original_weapons.size; i++)
    {
        weapon = self.original_weapons[i];

        if(!isDefined(weapon) || weapon == "none")
            continue;

        self giveweapon(weapon);

        if(isDefined(self.original_clip_ammo[weapon]))
            self setweaponammoclip(weapon, self.original_clip_ammo[weapon]);
        else
            self givestartammo(weapon);

        if(isDefined(self.original_stock_ammo[weapon]))
            self setweaponammostock(weapon, self.original_stock_ammo[weapon]);
    }

    restore_weapon = self.original_weapons[0];

    if(isDefined(self.original_current_weapon) && self.original_current_weapon != "none" && !self wr_isKeepWeapon(self.original_current_weapon))
        restore_weapon = self.original_current_weapon;

    if(isDefined(restore_weapon) && restore_weapon != "none")
        self switchtoweapon(restore_weapon);

    wr_clearRouletteState(self);

    self playLocalSound("zmb_cha_ching");
}
