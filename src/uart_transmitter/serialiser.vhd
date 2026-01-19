-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.vhdl_utils.all;
use work.constants.all;

entity serialiser is
  port (
    clk           : in std_logic; -- 300 MHz clock input
    rst           : in std_logic; -- master reset (MR in datasheet)
    parrallel_in  : in std_logic_vector(C_DATA_BUS_WIDTH_TX - 1 downto 0);
    i_wr_en       : in std_logic;
    i_wr_s_out_en : in std_logic;
    o_s_out       : out std_logic := '1'
  );
end serialiser;

architecture serialiser_rtl of serialiser is
  signal s_shift_hold_reg  : std_logic_vector(C_DATA_BUS_WIDTH_TX - 1 downto 0) := b"111111111111";
begin

  o_s_out <= s_shift_hold_reg(C_BIT_SHIFT_OUT);
  u_shifter : process (clk)
  begin
    if rising_edge(clk) then
      -- write out next bit
      if i_wr_s_out_en = '1' then
        -- shift in 1s as the bus idle state is 1 (wont matter but just incase)
        s_shift_hold_reg <= '1' & s_shift_hold_reg(C_DATA_BUS_WIDTH_TX - 1 downto 1);
      end if;

      -- read in
      if i_wr_en = '1' then
        s_shift_hold_reg <= parrallel_in;
      end if;
    end if;
  end process;

end serialiser_rtl;
