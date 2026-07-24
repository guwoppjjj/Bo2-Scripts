//==============================================================================
// BO2 (Plutonium) - Take Everything (remove perks, weapons, points)
// Usage: bind 2 "removeeverything"  |  exec tt.cfg  (alias: everything)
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
        player thread everything_command();
    }
}

everything_command()
{
    self endon("disconnect");
    level endon("game_ended");

    self notifyOnPlayerCommand("everything_notify", "everything");
    self notifyOnPlayerCommand("removeeverything_notify", "removeeverything");

    for(;;)
    {
        self waittill_any("everything_notify", "removeeverything_notify");
        self thread do_take_everything();
    }
}

do_take_everything()
{
    self endon("disconnect");

    self everything_take_perks();
    self everything_take_weapons();
    self everything_take_points();

    self playLocalSound("zmb_cha_ching");

    if(isDefined(level.bo2_viewerSentChat))
        self [[level.bo2_viewerSentChat]]("Take Everything");
    else
        self iprintln("^1Everything removed — perks, weapons, and points.");
}

everything_take_perks()
{
    if(isDefined(level.bo2_clearPerks))
    {
        self [[level.bo2_clearPerks]]();
        return;
    }

    perks = everything_get_all_perks();

    for(i = 0; i < perks.size; i++)
    {
        if(!self hasperk(perks[i]))
            continue;

        self UnSetPerk(perks[i]);
        self notify(perks[i] + "_stop");
    }

    self setmaxhealth(100);
    self.health = self.maxhealth;

    if(isDefined(self.num_perks))
        self.num_perks = 0;
}

everything_take_weapons()
{
    weapons = self getweaponslist();

    for(i = 0; i < weapons.size; i++)
    {
        weapon = weapons[i];

        if(!isDefined(weapon) || weapon == "none")
            continue;

        if(weapon == "knife_zm" || weapon == "bowie_knife_zm" || weapon == "tazer_knuckles_zm")
            continue;

        if(isSubStr(weapon, "knife") || isSubStr(weapon, "bowie"))
            continue;

        self takeweapon(weapon);
    }

    wait 0.1;

    self giveweapon("m1911_zm");
    wait 0.05;
    self givestartammo("m1911_zm");
    self switchtoweapon("m1911_zm");
}

everything_take_points()
{
    if(!isDefined(self.score) || self.score <= 0)
        return;

    points_removed = self.score;

    self maps\mp\zombies\_zm_score::minus_to_player_score(points_removed);
    self.score = 0;

    if(isDefined(self.pers) && isDefined(self.pers["score"]))
        self.pers["score"] = 0;

    if(self.score > 0)
        self maps\mp\zombies\_zm_score::minus_to_player_score(self.score);

    self.score = 0;
}

everything_get_all_perks()
{
    perks = [];
    perks[perks.size] = "specialty_armorvest";
    perks[perks.size] = "specialty_quickrevive";
    perks[perks.size] = "specialty_fastreload";
    perks[perks.size] = "specialty_rof";
    perks[perks.size] = "specialty_longersprint";
    perks[perks.size] = "specialty_flakjacket";
    perks[perks.size] = "specialty_deadshot";
    perks[perks.size] = "specialty_additionalprimaryweapon";
    perks[perks.size] = "specialty_scavenger";
    perks[perks.size] = "specialty_finalstand";
    perks[perks.size] = "specialty_grenadepulldeath";
    perks[perks.size] = "specialty_nomotionsensor";
    return perks;
}
