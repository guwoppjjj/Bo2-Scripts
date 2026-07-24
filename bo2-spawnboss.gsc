//==============================================================================
// BO2 (Plutonium) - Boss Spawner
// Origins (zm_tomb)     -> Panzer Soldat
// Mob of the Dead (zm_prison) -> Warden (Brutus)
// Tranzit (zm_transit)  -> Avogadro
// Usage: bind 7 "spawnboss"  |  exec tt.cfg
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
        player thread boss_command();
    }
}

boss_command()
{
    self endon("disconnect");
    level endon("game_ended");

    self notifyOnPlayerCommand("spawnboss_notify", "spawnboss");

    for(;;)
    {
        self waittill("spawnboss_notify");
        self thread spawn_boss();
    }
}

spawn_boss()
{
    mapname = getDvar("mapname");

    switch(mapname)
    {
        case "zm_tomb":
            self thread spawn_panzer();
            break;
        case "zm_prison":
            self thread spawn_warden();
            break;
        case "zm_transit":
            self thread spawn_avogadro();
            break;
        default:
            self iprintln("^1Boss spawn: Origins, Mob of the Dead, or Tranzit only.");
            break;
    }
}

boss_ensure_spawn_spot()
{
    spot = spawnStruct();
    forward = anglestoforward(self.angles);
    target = self.origin + (forward[0] * 220, forward[1] * 220, 0);

    trace = bulletTrace(target + (0, 0, 96), target + (0, 0, -320), false, self);
    if(isDefined(trace["position"]))
        target = trace["position"];

    spot.origin = target + (0, 0, 8);
    spot.angles = (0, self.angles[1], 0);
    spot.is_enabled = 1;
    spot.has_been_used = 0;

    return spot;
}

boss_get_spawn_zombie_fn(map_script)
{
    spawn_fn = getFunction(map_script, "spawn_zombie");

    if(!isDefined(spawn_fn))
        spawn_fn = getFunction("maps/mp/zombies/_zm", "spawn_zombie");

    if(!isDefined(spawn_fn))
        spawn_fn = getFunction("maps/mp/zombies/_zm_spawner", "spawn_zombie");

    return spawn_fn;
}

boss_wait_for_spawn(count_func, boss_name)
{
    self endon("disconnect");
    start_count = self [[count_func]]();

    for(i = 0; i < 30; i++)
    {
        wait 0.25;

        if(self [[count_func]]() > start_count)
        {
            self iprintln("^2" + boss_name + " spawned!");
            return;
        }
    }

    self iprintln("^1" + boss_name + " did not spawn — try again in an opened area.");
}

//==============================================================================
// Origins — Panzer Soldat
//==============================================================================

spawn_panzer()
{
    if(!isDefined(level.mechz_spawners) || !isDefined(level.mechz_spawners[0]))
    {
        self iprintln("^1Mechz spawners not ready — start a round first.");
        return;
    }

    if(!isDefined(level.mechz_left_to_spawn))
        level.mechz_left_to_spawn = 0;

    self boss_ensure_mechz_location();

    if(self boss_try_direct_panzer())
        return;

    level.mechz_left_to_spawn++;
    level notify("spawn_mechz");
    self iprintln("^3Panzer queued...");

    self thread boss_wait_for_spawn(::boss_count_panzer, "Panzer Soldat");
}

boss_ensure_mechz_location()
{
    spot = self boss_ensure_spawn_spot();

    if(!isDefined(level.zombie_mechz_locations))
        level.zombie_mechz_locations = [];

    level.zombie_mechz_locations[level.zombie_mechz_locations.size] = spot;
    level.mechz_force_spawn_pos = spot;
}

boss_try_direct_panzer()
{
    spawner = level.mechz_spawners[0];
    mechz_spawn_fn = getFunction("maps/mp/zombies/_zm_ai_mechz", "mechz_spawn");

    if(!isDefined(mechz_spawn_fn))
        return false;

    spawn_fn = boss_get_spawn_zombie_fn("maps/mp/zm_tomb");

    if(!isDefined(spawn_fn))
        return false;

    ai = [[spawn_fn]](spawner);

    if(!isDefined(ai))
        return false;

    ai thread [[mechz_spawn_fn]]();
    self iprintln("^2Panzer Soldat spawned!");
    return true;
}

boss_count_panzer()
{
    count = 0;
    zombies = getaiarray(level.zombie_team);

    for(i = 0; i < zombies.size; i++)
    {
        if(!isDefined(zombies[i]))
            continue;

        if(isDefined(zombies[i].is_mechz) && zombies[i].is_mechz && isAlive(zombies[i]))
            count++;
    }

    return count;
}

//==============================================================================
// Mob of the Dead — Warden (Brutus)
//==============================================================================

spawn_warden()
{
    if(!isDefined(level.brutus_spawners) || !isDefined(level.brutus_spawners[0]))
    {
        self iprintln("^1Warden spawners not ready — start a round first.");
        return;
    }

    self boss_ensure_brutus_location();

    if(self boss_try_direct_warden())
        return;

    level notify("spawn_brutus", 1);
    self iprintln("^3Warden queued...");

    self thread boss_wait_for_spawn(::boss_count_warden, "Warden");
}

boss_ensure_brutus_location()
{
    spot = self boss_ensure_spawn_spot();

    if(!isDefined(level.zombie_brutus_locations))
        level.zombie_brutus_locations = [];

    level.zombie_brutus_locations[level.zombie_brutus_locations.size] = spot;
}

boss_try_direct_warden()
{
    brutus_spawn_fn = getFunction("maps/mp/zombies/_zm_ai_brutus", "brutus_spawn");

    if(!isDefined(brutus_spawn_fn))
        return false;

    spawn_fn = boss_get_spawn_zombie_fn("maps/mp/zm_prison");

    if(!isDefined(spawn_fn))
        return false;

    ai = [[spawn_fn]](level.brutus_spawners[0]);

    if(!isDefined(ai))
        return false;

    ai thread [[brutus_spawn_fn]]();
    self iprintln("^2Warden spawned!");
    return true;
}

boss_count_warden()
{
    count = 0;
    zombies = getaiarray(level.zombie_team);

    for(i = 0; i < zombies.size; i++)
    {
        if(!isDefined(zombies[i]))
            continue;

        if(isDefined(zombies[i].is_brutus) && zombies[i].is_brutus && isAlive(zombies[i]))
            count++;
    }

    return count;
}

//==============================================================================
// Tranzit — Avogadro
//==============================================================================

spawn_avogadro()
{
    if(!isDefined(level.avogadro_spawners) || !level.avogadro_spawners.size)
    {
        spawner = getent("avogadro_zombie_spawner", "script_noteworthy");

        if(!isDefined(spawner))
        {
            self iprintln("^1Avogadro spawner not ready — start a round first.");
            return;
        }

        level.avogadro_spawners = array(spawner);
    }

    if(self boss_try_activate_avogadro())
        return;

    if(self boss_try_spawn_avogadro())
        return;

    self iprintln("^3Avogadro queued...");

    self thread boss_wait_for_spawn(::boss_count_avogadro, "Avogadro");
}

boss_try_activate_avogadro()
{
    if(!isDefined(level.avogadro) || !isAlive(level.avogadro))
        return false;

    spot = self boss_ensure_spawn_spot();
    avo = level.avogadro;
    teleport_fn = getFunction("maps/mp/zombies/_zm_ai_avogadro", "avogadro_teleport");

    if(!isDefined(teleport_fn))
        return false;

    avo notify("cloud_fx_end");
    avo notify("stop_find_flesh");
    avo notify("zombie_acquire_enemy");
    avo notify("stop_bus_attack");
    avo unlink();

    avo [[teleport_fn]](spot.origin, spot.angles, 0.5);
    avo.state = "idle";
    avo.ignoreall = 0;
    avo._in_cloud = undefined;

    self iprintln("^2Avogadro spawned!");
    return true;
}

boss_try_spawn_avogadro()
{
    if(isDefined(level.avogadro) && isAlive(level.avogadro))
        return false;

    spawner = level.avogadro_spawners[0];
    spawn_fn = boss_get_spawn_zombie_fn("maps/mp/zm_transit");

    if(!isDefined(spawn_fn))
        return false;

    ai = [[spawn_fn]](spawner, "avogadro");

    if(!isDefined(ai))
        return false;

    ai waittill("zombie_init_done");

    think_fn = getFunction("maps/mp/zombies/_zm_ai_avogadro", "avogadro_think");
    bus_fn = getFunction("maps/mp/zombies/_zm_ai_avogadro", "avogadro_bus_watcher");
    teleport_fn = getFunction("maps/mp/zombies/_zm_ai_avogadro", "avogadro_teleport");

    if(isDefined(think_fn))
        ai thread [[think_fn]]();

    if(isDefined(bus_fn))
        ai thread [[bus_fn]]();

    level.avogadro = ai;

    spot = self boss_ensure_spawn_spot();

    if(isDefined(teleport_fn))
    {
        ai notify("cloud_fx_end");
        ai unlink();
        ai [[teleport_fn]](spot.origin, spot.angles, 0.5);
    }
    else
        ai forceteleport(spot.origin, spot.angles);

    ai.state = "idle";
    ai.ignoreall = 0;

    self iprintln("^2Avogadro spawned!");
    return true;
}

boss_count_avogadro()
{
    count = 0;

    if(isDefined(level.avogadro) && isAlive(level.avogadro))
        count++;

    zombies = getaiarray(level.zombie_team);

    for(i = 0; i < zombies.size; i++)
    {
        if(!isDefined(zombies[i]))
            continue;

        if(zombies[i] == level.avogadro)
            continue;

        if(isDefined(zombies[i].is_avogadro) && zombies[i].is_avogadro && isAlive(zombies[i]))
            count++;
    }

    return count;
}
