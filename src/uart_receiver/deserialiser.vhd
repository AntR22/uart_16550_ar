-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.vhdl_utils.all;
use work.constants.all;

entity deserialiser is
  port(
    clk                                   : in std_logic; -- 300 MHz clock input
    rst                                   : in std_logic; -- master reset (MR in datasheet)
    i_shift_in                            : in std_logic;

    i_serial_in                           : in std_logic;

    o_parrallel_out                       : out std_logic_vector(C_DATA_BUS_WIDTH_OUT - 1 downto 0)
  );
end deserialiser;

architecture deserialiser_rtl of deserialiser is
  signal s_shift_hold_reg                 : std_logic_vector(C_DATA_BUS_WIDTH_OUT - 1 downto 0) := (others => '1') ;
begin

  u_shifter : process (clk)
  begin
    if rising_edge(clk) then
      if i_shift_in = '1' then
        -- shift into MSB 
        s_shift_hold_reg <= i_serial_in & s_shift_hold_reg(C_DATA_BUS_WIDTH_OUT - 1 downto 1);
      end if;
    end if;
  end process;

  o_parrallel_out <= s_shift_hold_reg;

end deserialiser_rtl;
