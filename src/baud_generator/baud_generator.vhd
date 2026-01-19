-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.constants.all;

entity baud_generator is
  port(
    clk                                   : in std_logic; -- 300 MHz clock input
    rst                                   : in std_logic; -- master reset (MR in datasheet)

    i_18MHz_strobe                        : in std_logic;
    i_divisor_latch                       : in std_logic_vector(C_DIVISOR_LATCH_SIZE - 1 downto 0);
    
    o_8_baud                              : out std_logic;
    o_16_baud                             : out std_logic    
  );
end baud_generator;

architecture baud_generator_rtl of baud_generator is
  signal s_divisor_latch_counter           : unsigned(C_DIVISOR_LATCH_SIZE downto 0);
  signal s_divisor_latch_doubled           : unsigned(C_DIVISOR_LATCH_SIZE downto 0);
begin

  -- shift left by 1 to double
  s_divisor_latch_doubled <= unsigned(i_divisor_latch & '0');

  u_count_divisor : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        o_16_baud <= '0';
        o_8_baud <= '0';
        s_divisor_latch_counter <= to_unsigned(1, s_divisor_latch_counter'length);
      else
        o_16_baud <= '0';
        o_8_baud <= '0';

        if s_divisor_latch_counter = unsigned(i_divisor_latch) then
          s_divisor_latch_counter <= s_divisor_latch_counter + 1;
          o_16_baud <= '1';
        elsif i_18MHz_strobe = '1' then
          s_divisor_latch_counter <= s_divisor_latch_counter + 1;
        end if;

        if s_divisor_latch_counter = s_divisor_latch_doubled then
          o_8_baud <= '1';
          o_16_baud <= '1';
          s_divisor_latch_counter <= to_unsigned(1, s_divisor_latch_counter'length);
        end if;
      end if;
    end if;
  end process;

end baud_generator_rtl;
