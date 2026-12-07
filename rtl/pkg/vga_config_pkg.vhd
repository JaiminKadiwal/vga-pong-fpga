package vga_config_pkg is 

    -- Horizontal VGA timing 
    constant H_ACTIVE : integer := 640;
    constant H_FRONT_PORCH : integer := 16; 
    constant H_SYNC_WIDTH : integer := 96; 
    constant H_BACK_PORCH : integer := 48;
    
    -- Vertical VGA timing 
    constant V_ACTIVE : integer := 480;
    constant V_FRONT_PORCH : integer := 10; 
    constant V_SYNC_WIDTH : integer := 2; 
    constant V_BACK_PORCH : integer := 33;
    
    -- Horizontal Constants 
    constant H_TOTAL : integer := H_ACTIVE + H_FRONT_PORCH +
                                    H_SYNC_WIDTH + H_BACK_PORCH;
    constant H_SYNC_START : integer := H_ACTIVE + H_FRONT_PORCH;
    constant H_SYNC_END : integer := H_SYNC_START + H_SYNC_WIDTH; 
    
    -- Vertical Constants
    constant V_TOTAL : integer := V_ACTIVE + V_FRONT_PORCH +
                                    V_SYNC_WIDTH + V_BACK_PORCH;
    constant V_SYNC_START : integer := V_ACTIVE + V_FRONT_PORCH;
    constant V_SYNC_END : integer := V_SYNC_START + V_SYNC_WIDTH;
    
    -- Frame update position 
    constant FRAME_X : integer := 0;
    constant FRAME_Y : integer := V_ACTIVE;
    
    -- Clock Frequencies 
    constant BOARD_CLK_HZ : integer := 12_000_000;
    constant PIXEL_CLK_HZ : integer := 25_175_258;
    constant FRAME_RATE_HZ : integer := 60;
    
end package vga_config_pkg; 
    
    