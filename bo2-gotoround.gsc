//==============================================================================
// BO2 - Go To Round (shared by round5 / round67 / round100 / round255 scripts)
// Always ends round (target - 1) so the game adds +1 and lands on the right round.
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

init()
{
    level.bo2_goToRound = ::bo2_goToRound;
    level.bo2_round_skip_busy = false;
}

bo2_killAllRoundZombies()
{
    zombies = getaiarray("axis");

    for(i = 0; i < zombies.size; i++)
    {
        if(isDefined(zombies[i]) && isAlive(zombies[i]))
            zombies[i] DoDamage(zombies[i].health + 99999, zombies[i].origin);
    }

    enemies = get_round_enemy_array();

    for(i = 0; i < enemies.size; i++)
    {
        if(isDefined(enemies[i]) && isAlive(enemies[i]))
            enemies[i] DoDamage(enemies[i].health + 99999, enemies[i].origin);
    }
}

bo2_roundSkipClamp(target_round)
{
    level endon("game_ended");
    level endon("bo2_round_skip_abort");

    for(i = 0; i < 100; i++)
    {
        if(isDefined(level.round_number) && level.round_number != target_round)
            level.round_number = target_round;

        wait 0.05;
    }
}

bo2_goToRound(target_round)
{
    if(!isDefined(target_round))
        return;

    if(target_round < 1)
        target_round = 1;

    if(target_round > 255)
        target_round = 255;

    if(isDefined(level.bo2_round_skip_busy) && level.bo2_round_skip_busy)
        return;

    level.bo2_round_skip_busy = true;

    level notify("bo2_round_skip_abort");
    wait 0.05;

    level thread bo2_roundSkipClamp(target_round);

    setDvar("timescale", "15");

    bo2_killAllRoundZombies();
    level.zombie_total = 0;
    level.zombie_total_subtract = 0;

    // Always 1 round behind — round end adds +1 (round 5 -> set 4, ends -> becomes 5)
    end_round = target_round - 1;
    level.round_number = end_round;

    bo2_killAllRoundZombies();
    level.zombie_total = 0;

    level notify("between_round_over");

    wait 0.4;

    setDvar("timescale", "1");

    if(isDefined(level.round_number))
    {
        if(level.round_number > target_round)
            level.round_number = target_round;
        else if(level.round_number < target_round)
            level.round_number = target_round;
    }

    wait 0.05;

    level.bo2_round_skip_busy = false;
}
