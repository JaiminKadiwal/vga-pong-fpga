package game_types_pkg is

    -- Screen types 
    type screen_t is (
        WELCOME,
        MENU,
        GAME,
        WINNER
    );
     
    -- Game modes 
    type game_mode_t is (
        PRACTICE, 
        TWO_PLAYER, 
        VS_COMPUTER
    );
    
end package game_types_pkg;