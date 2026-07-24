//==============================================================================
// BO2 - Tic Tac Toe Game
// Usage: bind key "tictactoe" in console to start game
// Commands: place1-place9 to place pieces (alternates X and O)
// Commands: tictactoereset to reset board, tictactoeexit to exit game
//==============================================================================

#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\zombies\_zm_utility;

init()
{
    level thread onPlayerConnect();
    
    // Initialize game state
    level.tictactoe_active = false;
    level.tictactoe_board = [];
    level.tictactoe_current_player = "X";
    level.tictactoe_game_over = false;
}

onPlayerConnect()
{
    level endon("game_ended");
    for(;;)
    {
        level waittill("connected", player);
        player thread setupTicTacToeCommands();
    }
}

setupTicTacToeCommands()
{
    self endon("disconnect");
    level endon("game_ended");
    
    // Setup main game command
    self thread tictactoe_main_command();
    
    // Setup placement commands
    self thread place1_command();
    self thread place2_command();
    self thread place3_command();
    self thread place4_command();
    self thread place5_command();
    self thread place6_command();
    self thread place7_command();
    self thread place8_command();
    self thread place9_command();
    
    // Setup control commands
    self thread tictactoe_reset_command();
    self thread tictactoe_exit_command();
}

tictactoe_main_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("tictactoe_notify", "tictactoe");
    
    for(;;)
    {
        self waittill("tictactoe_notify");
        self thread startTicTacToe();
    }
}

place1_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("place1_notify", "place1");
    
    for(;;)
    {
        self waittill("place1_notify");
        if(level.tictactoe_active && !level.tictactoe_game_over)
            self thread placePiece(0);
    }
}

place2_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("place2_notify", "place2");
    
    for(;;)
    {
        self waittill("place2_notify");
        if(level.tictactoe_active && !level.tictactoe_game_over)
            self thread placePiece(1);
    }
}

place3_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("place3_notify", "place3");
    
    for(;;)
    {
        self waittill("place3_notify");
        if(level.tictactoe_active && !level.tictactoe_game_over)
            self thread placePiece(2);
    }
}

place4_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("place4_notify", "place4");
    
    for(;;)
    {
        self waittill("place4_notify");
        if(level.tictactoe_active && !level.tictactoe_game_over)
            self thread placePiece(3);
    }
}

place5_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("place5_notify", "place5");
    
    for(;;)
    {
        self waittill("place5_notify");
        if(level.tictactoe_active && !level.tictactoe_game_over)
            self thread placePiece(4);
    }
}

place6_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("place6_notify", "place6");
    
    for(;;)
    {
        self waittill("place6_notify");
        if(level.tictactoe_active && !level.tictactoe_game_over)
            self thread placePiece(5);
    }
}

place7_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("place7_notify", "place7");
    
    for(;;)
    {
        self waittill("place7_notify");
        if(level.tictactoe_active && !level.tictactoe_game_over)
            self thread placePiece(6);
    }
}

place8_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("place8_notify", "place8");
    
    for(;;)
    {
        self waittill("place8_notify");
        if(level.tictactoe_active && !level.tictactoe_game_over)
            self thread placePiece(7);
    }
}

place9_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("place9_notify", "place9");
    
    for(;;)
    {
        self waittill("place9_notify");
        if(level.tictactoe_active && !level.tictactoe_game_over)
            self thread placePiece(8);
    }
}

tictactoe_reset_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("tictactoereset_notify", "tictactoereset");
    
    for(;;)
    {
        self waittill("tictactoereset_notify");
        if(level.tictactoe_active)
            self thread resetTicTacToe();
    }
}

tictactoe_exit_command()
{
    self endon("disconnect");
    level endon("game_ended");
    self notifyOnPlayerCommand("tictactoeexit_notify", "tictactoeexit");
    
    for(;;)
    {
        self waittill("tictactoeexit_notify");
        if(level.tictactoe_active)
            self thread exitTicTacToe();
    }
}

startTicTacToe()
{
    if(level.tictactoe_active)
    {
        self iprintln("^1Tic Tac Toe already active!");
        return;
    }
    
    level.tictactoe_active = true;
    level.tictactoe_game_over = false;
    level.tictactoe_current_player = "X";
    
    // Initialize empty board (0 = empty, 1 = X, 2 = O)
    level.tictactoe_board = [];
    for(i = 0; i < 9; i++)
    {
        level.tictactoe_board[i] = 0;
    }
    
    // Enable notarget (zombies ignore player)
    self.ignoreme = true;
    
    self iprintln("^2Tic Tac Toe Started!");
    self iprintln("^3Use place1-place9 to place pieces");
    self iprintln("^3Current player: ^2" + level.tictactoe_current_player);
    
    // Create the visual board
    self thread createTicTacToeBoard();
}

createTicTacToeBoard()
{
    self endon("disconnect");
    self endon("tictactoe_exit");
    
    // Store HUD elements for cleanup
    self.tictactoe_hud = [];
    
    // Create title
    title_hud = newClientHudElem(self);
    title_hud.alignX = "center";
    title_hud.alignY = "middle";
    title_hud.horzAlign = "center";
    title_hud.vertAlign = "middle";
    title_hud.x = 0;
    title_hud.y = -70;
    title_hud.fontScale = 1.2;
    title_hud.color = (1, 1, 0);
    title_hud.alpha = 1;
    title_hud.sort = 1000;
    title_hud setText("TIC TAC TOE");
    self.tictactoe_hud[self.tictactoe_hud.size] = title_hud;
    
    // Create current player indicator
    self.player_hud = newClientHudElem(self);
    self.player_hud.alignX = "center";
    self.player_hud.alignY = "middle";
    self.player_hud.horzAlign = "center";
    self.player_hud.vertAlign = "middle";
    self.player_hud.x = 0;
    self.player_hud.y = -50;
    self.player_hud.fontScale = 1.0;
    self.player_hud.color = (0, 1, 0);
    self.player_hud.alpha = 1;
    self.player_hud.sort = 1000;
    self.player_hud setText("Current Player: " + level.tictactoe_current_player);
    self.tictactoe_hud[self.tictactoe_hud.size] = self.player_hud;
    
    // Create grid lines (using | and - characters)
    // Vertical lines
    for(i = 0; i < 2; i++)
    {
        line_hud = newClientHudElem(self);
        line_hud.alignX = "center";
        line_hud.alignY = "center";
        line_hud.horzAlign = "center";
        line_hud.vertAlign = "center";
        line_hud.x = -20 + (i * 40);
        line_hud.y = 80;
        line_hud.fontScale = 2.0;
        line_hud.color = (1, 1, 1);
        line_hud.alpha = 1;
        line_hud.sort = 999;
        line_hud setText("|");
        self.tictactoe_hud[self.tictactoe_hud.size] = line_hud;
    }
    
    // Horizontal lines
    for(i = 0; i < 2; i++)
    {
        line_hud = newClientHudElem(self);
        line_hud.alignX = "center";
        line_hud.alignY = "center";
        line_hud.horzAlign = "center";
        line_hud.vertAlign = "center";
        line_hud.x = 0;
        line_hud.y = 60 + (i * 40);
        line_hud.fontScale = 1.0;
        line_hud.color = (1, 1, 1);
        line_hud.alpha = 1;
        line_hud.sort = 999;
        line_hud setText("------");
        self.tictactoe_hud[self.tictactoe_hud.size] = line_hud;
    }
    
    // Create 9 position elements (3x3 grid)
    self.board_positions = [];
    for(row = 0; row < 3; row++)
    {
        for(col = 0; col < 3; col++)
        {
            position = (row * 3) + col;
            
            pos_hud = newClientHudElem(self);
            pos_hud.alignX = "center";
            pos_hud.alignY = "center";
            pos_hud.horzAlign = "center";
            pos_hud.vertAlign = "center";
            pos_hud.x = -40 + (col * 40);
            pos_hud.y = 40 + (row * 40);
            pos_hud.fontScale = 1.8;
            pos_hud.color = (0.7, 0.7, 0.7);
            pos_hud.alpha = 1;
            pos_hud.sort = 1001;
            pos_hud setText("" + (position + 1));
            
            self.board_positions[position] = pos_hud;
            self.tictactoe_hud[self.tictactoe_hud.size] = pos_hud;
        }
    }
}

placePiece(position)
{
    // Check if position is already taken
    if(level.tictactoe_board[position] != 0)
    {
        self iprintln("^1Position already taken!");
        return;
    }
    
    // Place the piece
    if(level.tictactoe_current_player == "X")
    {
        level.tictactoe_board[position] = 1;
        self.board_positions[position] setText("X");
        self.board_positions[position].color = (1, 0, 0);
    }
    else
    {
        level.tictactoe_board[position] = 2;
        self.board_positions[position] setText("O");
        self.board_positions[position].color = (0, 0, 1);
    }
    
    // Play placement sound
    self playLocalSound("mouse_click");
    
    // Check for win or tie
    winner = checkWinner();
    if(winner != "")
    {
        level.tictactoe_game_over = true;
        if(winner == "TIE")
        {
            self iprintln("^3Game Over: It's a tie!");
            self.player_hud setText("GAME OVER: TIE!");
            self.player_hud.color = (1, 1, 0);
            
            // Execute random good or bad event for tie
            self thread executeTieEvent();
        }
        else
        {
            self iprintln("^2Game Over: " + winner + " wins!");
            self.player_hud setText("WINNER: " + winner + "!");
            self.player_hud.color = (0, 1, 0);
            
            // Execute random event based on winner
            self thread executeWinnerEvent(winner);
        }
        
        // Play win sound
        self playLocalSound("zmb_cha_ching");
        return;
    }
    
    // Switch players
    if(level.tictactoe_current_player == "X")
    {
        level.tictactoe_current_player = "O";
    }
    else
    {
        level.tictactoe_current_player = "X";
    }
    
    // Update player indicator
    self.player_hud setText("Current Player: " + level.tictactoe_current_player);
    
    // Show which piece was just placed
    placed_piece = "";
    if(level.tictactoe_current_player == "X")
        placed_piece = "O";
    else
        placed_piece = "X";
    
    self iprintln("^3Placed " + placed_piece + " at position " + (position + 1));
}

checkWinner()
{
    board = level.tictactoe_board;
    
    // Check rows
    for(i = 0; i < 3; i++)
    {
        if(board[i*3] != 0 && board[i*3] == board[i*3+1] && board[i*3+1] == board[i*3+2])
        {
            if(board[i*3] == 1)
                return "X";
            else
                return "O";
        }
    }
    
    // Check columns
    for(i = 0; i < 3; i++)
    {
        if(board[i] != 0 && board[i] == board[i+3] && board[i+3] == board[i+6])
        {
            if(board[i] == 1)
                return "X";
            else
                return "O";
        }
    }
    
    // Check diagonals
    if(board[0] != 0 && board[0] == board[4] && board[4] == board[8])
    {
        if(board[0] == 1)
            return "X";
        else
            return "O";
    }
    
    if(board[2] != 0 && board[2] == board[4] && board[4] == board[6])
    {
        if(board[2] == 1)
            return "X";
        else
            return "O";
    }
    
    // Check for tie (board full)
    board_full = true;
    for(i = 0; i < 9; i++)
    {
        if(board[i] == 0)
        {
            board_full = false;
            break;
        }
    }
    
    if(board_full)
    {
        return "TIE";
    }
    
    return "";
}

resetTicTacToe()
{
    if(level.tictactoe_game_over)
    {
        level.tictactoe_game_over = false;
    }
    
    level.tictactoe_current_player = "X";
    
    // Clear board
    for(i = 0; i < 9; i++)
    {
        level.tictactoe_board[i] = 0;
        self.board_positions[i] setText("" + (i + 1));
        self.board_positions[i].color = (0.7, 0.7, 0.7);
    }
    
    // Update player indicator
    self.player_hud setText("Current Player: " + level.tictactoe_current_player);
    self.player_hud.color = (0, 1, 0);
    
    self iprintln("^2Tic Tac Toe board reset!");
}

exitTicTacToe()
{
    level.tictactoe_active = false;
    level.tictactoe_game_over = false;
    
    // Disable notarget (zombies can target player again)
    self.ignoreme = false;
    
    // Clean up all HUD elements
    if(isDefined(self.tictactoe_hud))
    {
        for(i = 0; i < self.tictactoe_hud.size; i++)
        {
            if(isDefined(self.tictactoe_hud[i]))
                self.tictactoe_hud[i] destroy();
        }
        self.tictactoe_hud = undefined;
    }
    
    if(isDefined(self.board_positions))
        self.board_positions = undefined;
    
    if(isDefined(self.player_hud))
        self.player_hud = undefined;
    
    self notify("tictactoe_exit");
    self iprintln("^2Tic Tac Toe exited!");
}

executeWinnerEvent(winner)
{
    self endon("disconnect");
    
    wait 2.0; // Wait 2 seconds after win announcement
    
    if(winner == "O")
    {
        // O wins = GOOD EVENTS
        good_events = [];
        good_events[0] = "maxammo";
        good_events[1] = "pap_current";
        good_events[2] = "perkaholic";
        good_events[3] = "randomperk";
        good_events[4] = "powerup_rain";
        
        random_event = good_events[randomint(good_events.size)];
        self thread executeTTTGoodEvent(random_event);
    }
    else if(winner == "X")
    {
        // X wins = BAD EVENTS
        bad_events = [];
        bad_events[0] = "take_ammo";
        bad_events[1] = "skip_5_rounds";
        bad_events[2] = "take_perks";
        bad_events[3] = "take_guns";
        bad_events[4] = "bean_boozled";
        
        random_event = bad_events[randomint(bad_events.size)];
        self thread executeTTTBadEvent(random_event);
    }
}

executeTTTGoodEvent(event_type)
{
    self endon("disconnect");
    
    switch(event_type)
    {
        case "maxammo":
            self iprintln("^2O WINS: Max Ammo!");
            // Give max ammo
            player_weapons = self getweaponslist();
            for(i = 0; i < player_weapons.size; i++)
            {
                current_weapon = player_weapons[i];
                if(isDefined(current_weapon) && current_weapon != "none" && current_weapon != "knife_zm")
                {
                    max_clip_ammo = weaponclipsize(current_weapon);
                    max_stock_ammo = weaponmaxammo(current_weapon);
                    if(max_clip_ammo > 0)
                        self setweaponammoclip(current_weapon, max_clip_ammo);
                    if(max_stock_ammo > 0)
                        self setweaponammostock(current_weapon, max_stock_ammo);
                }
            }
            break;
            
        case "pap_current":
            self iprintln("^2O WINS: Pack-a-Punch Current Weapon!");
            current_weapon = self getcurrentweapon();
            if(isDefined(current_weapon) && current_weapon != "none" && current_weapon != "knife_zm")
            {
                if(!self maps\mp\zombies\_zm_weapons::is_weapon_upgraded(current_weapon))
                {
                    if(isDefined(level.zombie_weapons[current_weapon]) && isDefined(level.zombie_weapons[current_weapon].upgrade_name))
                    {
                        upgrade_weapon = level.zombie_weapons[current_weapon].upgrade_name;
                        self takeweapon(current_weapon);
                        self giveweapon(upgrade_weapon);
                        self givemaxammo(upgrade_weapon);
                        self switchtoweapon(upgrade_weapon);
                        self playLocalSound("zmb_perks_packa_upgrade");
                    }
                    else
                    {
                        self iprintln("^3Weapon cannot be Pack-a-Punched!");
                    }
                }
                else
                {
                    self iprintln("^3Weapon already Pack-a-Punched!");
                }
            }
            break;
            
        case "perkaholic":
            self iprintln("^2O WINS: Perkaholic - All Perks!");
            all_perks = [];
            all_perks[0] = "specialty_armorvest";
            all_perks[1] = "specialty_quickrevive";
            all_perks[2] = "specialty_fastreload";
            all_perks[3] = "specialty_rof";
            all_perks[4] = "specialty_longersprint";
            all_perks[5] = "specialty_flakjacket";
            all_perks[6] = "specialty_deadshot";
            all_perks[7] = "specialty_additionalprimaryweapon";
            all_perks[8] = "specialty_finalstand";
            all_perks[9] = "specialty_scavenger";
            
            for(i = 0; i < all_perks.size; i++)
            {
                if(!self hasperk(all_perks[i]))
                {
                    self maps\mp\zombies\_zm_perks::give_perk(all_perks[i]);
                    wait 0.1;
                }
            }
            break;
            
        case "randomperk":
            self iprintln("^2O WINS: Random Perk!");
            // Give random perk
            all_perks = [];
            all_perks[0] = "specialty_armorvest";
            all_perks[1] = "specialty_quickrevive";
            all_perks[2] = "specialty_fastreload";
            all_perks[3] = "specialty_rof";
            all_perks[4] = "specialty_longersprint";
            all_perks[5] = "specialty_flakjacket";
            all_perks[6] = "specialty_deadshot";
            all_perks[7] = "specialty_additionalprimaryweapon";
            all_perks[8] = "specialty_finalstand";
            all_perks[9] = "specialty_scavenger";
            
            available_perks = [];
            for(i = 0; i < all_perks.size; i++)
            {
                if(!self hasperk(all_perks[i]))
                    available_perks[available_perks.size] = all_perks[i];
            }
            
            if(available_perks.size > 0)
            {
                random_perk = available_perks[randomint(available_perks.size)];
                self maps\mp\zombies\_zm_perks::give_perk(random_perk);
            }
            break;
            
        case "powerup_rain":
            self iprintln("^2O WINS: Power-Up Rain!");
            // Spawn 6 random powerups around player
            powerups = [];
            powerups[0] = "double_points";
            powerups[1] = "insta_kill";
            powerups[2] = "full_ammo";
            powerups[3] = "nuke";
            powerups[4] = "carpenter";
            
            for(i = 0; i < 6; i++)
            {
                angle = randomfloat(360);
                distance = 80 + randomfloat(120);
                offset_x = cos(angle) * distance;
                offset_y = sin(angle) * distance;
                spawn_pos = self.origin + (offset_x, offset_y, 50);
                
                random_powerup = powerups[randomint(powerups.size)];
                level thread maps\mp\zombies\_zm_powerups::specific_powerup_drop(random_powerup, spawn_pos);
                wait 0.5;
            }
            break;
    }
}

executeTTTBadEvent(event_type)
{
    self endon("disconnect");
    
    switch(event_type)
    {
        case "take_ammo":
            self iprintln("^1X WINS: All Ammo Taken!");
            player_weapons = self getweaponslist();
            for(i = 0; i < player_weapons.size; i++)
            {
                current_weapon = player_weapons[i];
                if(current_weapon != "knife_zm")
                {
                    self setweaponammoclip(current_weapon, 0);
                    self setweaponammostock(current_weapon, 0);
                }
            }
            break;
            
        case "skip_5_rounds":
            self iprintln("^1X WINS: Skipping 5 Rounds!");
            for(j = 0; j < 5; j++)
            {
                // Kill all zombies to skip round
                zombies = getaiarray("axis");
                for(i = 0; i < zombies.size; i++)
                {
                    if(isDefined(zombies[i]) && isAlive(zombies[i]))
                    {
                        zombies[i] DoDamage(zombies[i].health + 1000, zombies[i].origin);
                    }
                }
                level.zombie_total = 0;
                wait 2.0;
            }
            break;
            
        case "take_perks":
            self iprintln("^1X WINS: All Perks Taken!");
            all_perks = [];
            all_perks[0] = "specialty_armorvest";
            all_perks[1] = "specialty_quickrevive";
            all_perks[2] = "specialty_fastreload";
            all_perks[3] = "specialty_rof";
            all_perks[4] = "specialty_longersprint";
            all_perks[5] = "specialty_flakjacket";
            all_perks[6] = "specialty_deadshot";
            all_perks[7] = "specialty_additionalprimaryweapon";
            all_perks[8] = "specialty_finalstand";
            all_perks[9] = "specialty_scavenger";
            
            for(i = 0; i < all_perks.size; i++)
            {
                if(self hasperk(all_perks[i]))
                {
                    self unsetperk(all_perks[i]);
                    if(isDefined(self.perk_hud) && isDefined(self.perk_hud[all_perks[i]]))
                    {
                        self.perk_hud[all_perks[i]] destroy();
                        self.perk_hud[all_perks[i]] = undefined;
                    }
                }
            }
            self setmaxhealth(100);
            self.health = self.maxhealth;
            break;
            
        case "take_guns":
            self iprintln("^1X WINS: All Weapons Taken!");
            self takeallweapons();
            self giveweapon("m1911_zm");
            self setweaponammoclip("m1911_zm", weaponclipsize("m1911_zm"));
            self setweaponammostock("m1911_zm", weaponmaxammo("m1911_zm"));
            self switchtoweapon("m1911_zm");
            break;
            
        case "bean_boozled":
            self iprintln("^1X WINS: Bean Boozled Challenge!");
            self iprintln("^3Time for Bean Boozled! Good luck!");
            // Just a notification - physical challenge
            break;
    }
}

executeTieEvent()
{
    self endon("disconnect");
    
    wait 2.0; // Wait 2 seconds after tie announcement
    
    // 50/50 chance for good or bad event
    random_choice = randomint(2); // 0 or 1
    
    if(random_choice == 0)
    {
        // GOOD EVENT - Random from O wins list
        good_events = [];
        good_events[0] = "maxammo";
        good_events[1] = "pap_current";
        good_events[2] = "perkaholic";
        good_events[3] = "randomperk";
        good_events[4] = "powerup_rain";
        
        random_event = good_events[randomint(good_events.size)];
        self iprintln("^2TIE RESULT: Good Event!");
        self thread executeTTTGoodEvent(random_event);
    }
    else
    {
        // BAD EVENT - Random from X wins list
        bad_events = [];
        bad_events[0] = "take_ammo";
        bad_events[1] = "skip_5_rounds";
        bad_events[2] = "take_perks";
        bad_events[3] = "take_guns";
        bad_events[4] = "bean_boozled";
        
        random_event = bad_events[randomint(bad_events.size)];
        self iprintln("^1TIE RESULT: Bad Event!");
        self thread executeTTTBadEvent(random_event);
    }
}