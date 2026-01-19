-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.vhdl_utils.all;
use work.constants.all;

entity tx_data_format is
  port (
    i_data : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);

    i_line_control_reg : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);

    o_data : out std_logic_vector(C_DATA_BUS_WIDTH_TX - 1 downto 0)
  );
end tx_data_format;

architecture tx_data_format_rtl of tx_data_format is
  signal s_num_of_char_bits  : std_logic_vector(1 downto 0) := b"00";
  signal s_num_of_stop_bits  : std_logic;
  signal s_parity_bit_en     : std_logic;
  signal s_even_parity_bit   : std_logic;
  signal s_stick_parity_bit  : std_logic;
  signal s_break_cntrl_bit   : std_logic;

begin
  s_num_of_char_bits <= i_line_control_reg(C_MSB_NUMCHAR downto C_LSB_NUMCHAR);
  s_num_of_stop_bits <= i_line_control_reg(C_STOP_BIT_LCR);
  s_parity_bit_en    <= i_line_control_reg(C_PARITY_BIT_LCR);
  s_even_parity_bit  <= i_line_control_reg(C_PARITY_SEL_BIT);
  s_stick_parity_bit <= i_line_control_reg(C_STICKY_BIT);
  s_break_cntrl_bit  <= i_line_control_reg(C_BRK_CNTRL_BIT);

  -- sensitive to if data or LCR contents change
  u_format : process (i_data, i_line_control_reg)
  begin
    -- default entire frame to be logic 1 so we can ignore formatting stop bits (control handles the shift timing)
    o_data <= b"111111111111";

    -- put start bit
    o_data(C_START_BIT) <= '0';

    -- lsb align everything
    case s_num_of_char_bits is
      when C_CHAR_5 =>
        -- break sets all data bits to 0
        if s_break_cntrl_bit = '1' then
          if s_parity_bit_en = '1' then
            o_data(C_CHAR_5_MSB + C_PARITY_BIT_INCR_LCR downto C_CHAR_LSB) <= b"000000";
          else
            o_data(C_CHAR_5_MSB downto C_CHAR_LSB) <= b"00000";
          end if;
        else
          -- set data
          o_data(C_CHAR_5_MSB downto C_CHAR_LSB) <= i_data(C_CHAR_5_MSB - 1 downto 0);
          -- check parity,
          if s_parity_bit_en = '1' then
            -- even or odd parity bit gen
            if s_even_parity_bit = '1' then
              if s_stick_parity_bit = '1' then
                o_data(C_CHAR_5_MSB + C_PARITY_BIT_INCR_LCR) <= '0';
              else
                o_data(C_CHAR_5_MSB + C_PARITY_BIT_INCR_LCR) <= xor_reduce(i_data(C_CHAR_5_MSB - 1 downto 0));
              end if;
            else
              if s_stick_parity_bit = '1' then
                o_data(C_CHAR_5_MSB + C_PARITY_BIT_INCR_LCR) <= '1';
              else
                o_data(C_CHAR_5_MSB + C_PARITY_BIT_INCR_LCR) <= xnor_reduce(i_data(C_CHAR_5_MSB - 1 downto 0));
              end if;
            end if;
          end if;
        end if;
      when C_CHAR_6 =>
        if s_break_cntrl_bit = '1' then
          if s_parity_bit_en = '1' then
            o_data(C_CHAR_6_MSB + C_PARITY_BIT_INCR_LCR downto C_CHAR_LSB) <= b"0000000";
          else
            o_data(C_CHAR_6_MSB downto C_CHAR_LSB) <= b"000000";
          end if;
        else
          -- set data
          o_data(C_CHAR_6_MSB downto C_CHAR_LSB) <= i_data(C_CHAR_6_MSB - 1 downto 0);
          -- check parity,
          if s_parity_bit_en = '1' then
            -- even or odd parity bit gen
            if s_even_parity_bit = '1' then
              if s_stick_parity_bit = '1' then
                o_data(C_CHAR_6_MSB + C_PARITY_BIT_INCR_LCR) <= '0';
              else
                o_data(C_CHAR_6_MSB + C_PARITY_BIT_INCR_LCR) <= xor_reduce(i_data(C_CHAR_6_MSB - 1 downto 0));
              end if;
            else
              if s_stick_parity_bit = '1' then
                o_data(C_CHAR_6_MSB + C_PARITY_BIT_INCR_LCR) <= '1';
              else
                o_data(C_CHAR_6_MSB + C_PARITY_BIT_INCR_LCR) <= xnor_reduce(i_data(C_CHAR_6_MSB - 1 downto 0));
              end if;
            end if;
          end if;
        end if;
      when C_CHAR_7 =>
        if s_break_cntrl_bit = '1' then
          if s_parity_bit_en = '1' then
            o_data(C_CHAR_7_MSB + C_PARITY_BIT_INCR_LCR downto C_CHAR_LSB) <= b"00000000";
          else
            o_data(C_CHAR_7_MSB downto C_CHAR_LSB) <= b"0000000";
          end if;
        else
          -- set data
          o_data(C_CHAR_7_MSB downto C_CHAR_LSB) <= i_data(C_CHAR_7_MSB - 1 downto 0);
          -- check parity,
          if s_parity_bit_en = '1' then
            -- even or odd parity bit gen
            if s_even_parity_bit = '1' then
              if s_stick_parity_bit = '1' then
                o_data(C_CHAR_7_MSB + C_PARITY_BIT_INCR_LCR) <= '0';
              else
                o_data(C_CHAR_7_MSB + C_PARITY_BIT_INCR_LCR) <= xor_reduce(i_data(C_CHAR_7_MSB - 1 downto 0));
              end if;
            else
              if s_stick_parity_bit = '1' then
                o_data(C_CHAR_7_MSB + C_PARITY_BIT_INCR_LCR) <= '1';
              else
                o_data(C_CHAR_7_MSB + C_PARITY_BIT_INCR_LCR) <= xnor_reduce(i_data(C_CHAR_7_MSB - 1 downto 0));
              end if;
            end if;
          end if;
        end if;
      when C_CHAR_8 =>
        if s_break_cntrl_bit = '1' then
          if s_parity_bit_en = '1' then
            o_data(C_CHAR_8_MSB + C_PARITY_BIT_INCR_LCR downto C_CHAR_LSB) <= b"000000000";
          else
            o_data(C_CHAR_8_MSB downto C_CHAR_LSB) <= b"00000000";
          end if;
        else
          -- set data
          o_data(C_CHAR_8_MSB downto C_CHAR_LSB) <= i_data(C_CHAR_8_MSB - 1 downto 0);
          -- check parity,
          if s_parity_bit_en = '1' then
            -- even or odd parity bit gen
            if s_even_parity_bit = '1' then
              if s_stick_parity_bit = '1' then
                o_data(C_CHAR_8_MSB + C_PARITY_BIT_INCR_LCR) <= '0';
              else
                o_data(C_CHAR_8_MSB + C_PARITY_BIT_INCR_LCR) <= xor_reduce(i_data(C_CHAR_8_MSB - 1 downto 0));
              end if;
            else
              if s_stick_parity_bit = '1' then
                o_data(C_CHAR_8_MSB + C_PARITY_BIT_INCR_LCR) <= '1';
              else
                o_data(C_CHAR_8_MSB + C_PARITY_BIT_INCR_LCR) <= xnor_reduce(i_data(C_CHAR_8_MSB - 1 downto 0));
              end if;
            end if;
          end if;
        end if;
      when others =>
        null;
    end case;
  end process;

end tx_data_format_rtl;
