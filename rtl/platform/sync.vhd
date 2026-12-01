--Metastability general block with variable inputs, so only one block can sync all buttons
-- Ports and timing: docs/interfaces.md
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity sync is
    generic (
        WIDTH : natural := 4
    );
    port (
        clk : in std_logic; --clock
        d_in : in std_logic_vector(WIDTH - 1 downto 0); --Raw inputs
        d_out : out std_logic_vector(WIDTH - 1 downto 0) --Stable outputs
    );
end entity;

architecture arch of sync is
    type sync_matrix_t is array(natural range <>) of std_logic_vector(2 downto 0); --Array with 3 col, custom type
    signal stable_ff : sync_matrix_t(WIDTH - 1 downto 0) := (others => (others => '0')); --matrix with 3 col and WIDTH rows
begin
    assign_out : for i in 0 to WIDTH - 1 generate --Wire last col to output
        d_out(i) <= stable_ff(i)(2);
    end generate;
    process (clk) begin
        if rising_edge(clk) then
            for i in 0 to WIDTH - 1 loop
                stable_ff(i)(0) <= d_in(i); --stability ff 1
                stable_ff(i)(1) <= stable_ff(i)(0); --stability ff 2
                stable_ff(i)(2) <= stable_ff(i)(1); --stability ff 3
            end loop;
        end if;
    end process;
end architecture;