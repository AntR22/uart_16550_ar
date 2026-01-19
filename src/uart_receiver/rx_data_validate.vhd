-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.vhdl_utils.all;
use work.constants.all;

entity rx_data_validate is
  port (
    i_data             : in std_logic_vector(C_DATA_BUS_WIDTH_IN - 1 downto 0);
    i_line_control_reg : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    o_data             : out std_logic_vector(C_DATA_BUS_WIDTH_IN - 1 downto 0)
  );
end rx_data_validate;

architecture rx_data_validate_rtl of rx_data_validate is
  signal s_num_of_char_bits : std_logic_vector(1 downto 0);
  signal s_parity_bit_en    : std_logic;
  signal s_even_parity_bit  : std_logic;
  signal s_stick_parity_bit : std_logic;

begin
  s_num_of_char_bits <= i_line_control_reg(C_MSB_NUMCHAR downto C_LSB_NUMCHAR);
  s_parity_bit_en    <= i_line_control_reg(C_PARITY_BIT_LCR);
  s_even_parity_bit  <= i_line_control_reg(C_PARITY_SEL_BIT);
  s_stick_parity_bit <= i_line_control_reg(C_STICKY_BIT);

  -- always expect only 1 stop bit to have been read in as final character
  -- data in is MSB aligned with junk padding
  -- data out is LSB aligned with 0s padded
  u_validate : process (i_data, i_line_control_reg)
  begin
    case s_num_of_char_bits is
      when C_CHAR_5 =>
        -- invalid stop bit
        if i_data(C_STOP_BIT) = '0' then
          o_data(C_FRAMING_ERR) <= '1';
        else
          o_data(C_FRAMING_ERR) <= '0';
        end if;

        if s_parity_bit_en = '1' then

          o_data(C_DATA_MSB downto 0) <= "000" & i_data(C_CHAR_MSB downto C_CHAR_5_LSB);
          if i_data(C_CHAR_MSB downto C_CHAR_5_LSB) = "00000" then
            o_data(C_BREAK_INTR) <= '1';
          else
            o_data(C_BREAK_INTR) <= '0';
          end if;

          if s_even_parity_bit = '1' and s_stick_parity_bit = '1' then
            if i_data(C_PARITY_BIT) = '0' then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          elsif s_even_parity_bit = '1' and s_stick_parity_bit = '0' then
            if i_data(C_PARITY_BIT) = xor_reduce(i_data(C_CHAR_MSB downto C_CHAR_5_LSB)) then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          elsif s_even_parity_bit = '0' and s_stick_parity_bit = '1' then
            if i_data(C_PARITY_BIT) = '1' then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          elsif s_even_parity_bit = '0' and s_stick_parity_bit = '0' then
            if i_data(C_PARITY_BIT) = xnor_reduce(i_data(C_CHAR_MSB downto C_CHAR_5_LSB)) then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;
          end if;

        else
          o_data(C_DATA_MSB downto 0) <= "000" & i_data(C_CHAR_MSB + 1 downto C_CHAR_5_LSB + 1);
          o_data(C_PARITY_ERR)        <= '0';

          if i_data(C_CHAR_MSB + 1 downto C_CHAR_5_LSB + 1) = "00000" then
            o_data(C_BREAK_INTR) <= '1';
          else
            o_data(C_BREAK_INTR) <= '0';
          end if;
        end if;

      when C_CHAR_6 =>

        if i_data(C_STOP_BIT) = '0' then
          o_data(C_FRAMING_ERR) <= '1';
        else
          o_data(C_FRAMING_ERR) <= '0';
        end if;

        if s_parity_bit_en = '1' then

          o_data(C_DATA_MSB downto 0) <= "00" & i_data(C_CHAR_MSB downto C_CHAR_6_LSB);
          if i_data(C_CHAR_MSB downto C_CHAR_6_LSB) = "000000" then
            o_data(C_BREAK_INTR) <= '1';
          else
            o_data(C_BREAK_INTR) <= '0';
          end if;

          if s_even_parity_bit = '1' and s_stick_parity_bit = '1' then
            if i_data(C_PARITY_BIT) = '0' then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          elsif s_even_parity_bit = '1' and s_stick_parity_bit = '0' then
            if i_data(C_PARITY_BIT) = xor_reduce(i_data(C_CHAR_MSB downto C_CHAR_6_LSB)) then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          elsif s_even_parity_bit = '0' and s_stick_parity_bit = '1' then
            if i_data(C_PARITY_BIT) = '1' then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          elsif s_even_parity_bit = '0' and s_stick_parity_bit = '0' then
            if i_data(C_PARITY_BIT) = xnor_reduce(i_data(C_CHAR_MSB downto C_CHAR_6_LSB)) then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          end if;

        else
          o_data(C_DATA_MSB downto 0) <= "00" & i_data(C_CHAR_MSB + 1 downto C_CHAR_6_LSB + 1);
          o_data(C_PARITY_ERR)        <= '0';

          if i_data(C_CHAR_MSB + 1 downto C_CHAR_6_LSB + 1) = "000000" then
            o_data(C_BREAK_INTR) <= '1';
          else
            o_data(C_BREAK_INTR) <= '0';
          end if;
        end if;

      when C_CHAR_7 =>

        if i_data(C_STOP_BIT) = '0' then
          o_data(C_FRAMING_ERR) <= '1';
        else
          o_data(C_FRAMING_ERR) <= '0';
        end if;

        if s_parity_bit_en = '1' then

          o_data(C_DATA_MSB downto 0) <= "0" & i_data(C_CHAR_MSB downto C_CHAR_7_LSB);
          if i_data(C_CHAR_MSB downto C_CHAR_7_LSB) = "0000000" then
            o_data(C_BREAK_INTR) <= '1';
          else
            o_data(C_BREAK_INTR) <= '0';
          end if;

          if s_even_parity_bit = '1' and s_stick_parity_bit = '1' then
            if i_data(C_PARITY_BIT) = '0' then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          elsif s_even_parity_bit = '1' and s_stick_parity_bit = '0' then
            if i_data(C_PARITY_BIT) = xor_reduce(i_data(C_CHAR_MSB downto C_CHAR_7_LSB)) then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          elsif s_even_parity_bit = '0' and s_stick_parity_bit = '1' then
            if i_data(C_PARITY_BIT) = '1' then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          elsif s_even_parity_bit = '0' and s_stick_parity_bit = '0' then
            if i_data(C_PARITY_BIT) = xnor_reduce(i_data(C_CHAR_MSB downto C_CHAR_7_LSB)) then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          end if;

        else
          o_data(C_DATA_MSB downto 0) <= "0" & i_data(C_CHAR_MSB + 1 downto C_CHAR_7_LSB + 1);
          o_data(C_PARITY_ERR)        <= '0';

          if i_data(C_CHAR_MSB + 1 downto C_CHAR_7_LSB + 1) = "0000000" then
            o_data(C_BREAK_INTR) <= '1';
          else
            o_data(C_BREAK_INTR) <= '0';
          end if;
        end if;

      when C_CHAR_8 =>

        if i_data(C_STOP_BIT) = '0' then
          o_data(C_FRAMING_ERR) <= '1';
        else
          o_data(C_FRAMING_ERR) <= '0';
        end if;

        if s_parity_bit_en = '1' then

          o_data(C_DATA_MSB downto 0) <= i_data(C_CHAR_MSB downto C_CHAR_8_LSB);
          if i_data(C_CHAR_MSB downto C_CHAR_8_LSB) = "00000000" then
            o_data(C_BREAK_INTR) <= '1';
          else
            o_data(C_BREAK_INTR) <= '0';
          end if;

          if s_even_parity_bit = '1' and s_stick_parity_bit = '1' then
            if i_data(C_PARITY_BIT) = '0' then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          elsif s_even_parity_bit = '1' and s_stick_parity_bit = '0' then
            if i_data(C_PARITY_BIT) = xor_reduce(i_data(C_CHAR_MSB downto C_CHAR_8_LSB)) then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          elsif s_even_parity_bit = '0' and s_stick_parity_bit = '1' then
            if i_data(C_PARITY_BIT) = '1' then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;

          elsif s_even_parity_bit = '0' and s_stick_parity_bit = '0' then
            if i_data(C_PARITY_BIT) = xnor_reduce(i_data(C_CHAR_MSB downto C_CHAR_8_LSB)) then
              o_data(C_PARITY_ERR) <= '0';
            else
              o_data(C_PARITY_ERR) <= '1';
            end if;
          end if;

        else
          o_data(C_DATA_MSB downto 0) <= i_data(C_CHAR_MSB + 1 downto C_CHAR_8_LSB + 1);
          o_data(C_PARITY_ERR)        <= '0';

          if i_data(C_CHAR_MSB + 1 downto C_CHAR_8_LSB + 1) = "00000000" then
            o_data(C_BREAK_INTR) <= '1';
          else
            o_data(C_BREAK_INTR) <= '0';
          end if;
        end if;
      when others =>
        o_data <= b"00000000000";
    end case;

  end process;

end rx_data_validate_rtl;
