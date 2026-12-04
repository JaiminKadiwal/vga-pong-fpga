-- buttons
-- All 4 buttons: invert (active low in), sync, debounce.
-- Bit order: 0 P1 up, 1 P1 down, 2 P2 up, 3 P2 down
-- Ports and timing: docs/interfaces.md

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
entity buttons is
    port (
        clk : in std_logic;
        btn_i : in std_logic_vector(3 downto 0);
        held_o : out std_logic_vector(3 downto 0)

    );
end entity;

architecture arch of buttons is
    component sync is
        generic (
            WIDTH : natural
        );
        port (
            clk : in std_logic; --clock
            d_in : in std_logic_vector(WIDTH - 1 downto 0); --Raw inputs
            d_out : out std_logic_vector(WIDTH - 1 downto 0) --Stable outputs
        );
    end component;

    component debounce is
        generic (
            WIDTH : natural
        );
        port (
            clk : in std_logic; --Debounce clock
            d_in : in std_logic; --Active high (1 = pressed), already synced by sync
            d_out : out std_logic
        );
    end component;
    signal btn_inv, btn_synced : std_logic_vector(3 downto 0) := (others => '0');

begin
    btn_inv <= not btn_i;
    sync1 : sync
    generic map(
        WIDTH => 4
    )
    port map(
        clk => clk,
        d_in => btn_inv,
        d_out => btn_synced
    );

    debounce1 : for i in 0 to 3 generate
    begin
        debounce_inst : debounce
        generic map(
            WIDTH => 20
        )
        port map(
            clk => clk,
            d_in => btn_synced(i),
            d_out => held_o(i)
        );
    end generate;
end architecture;