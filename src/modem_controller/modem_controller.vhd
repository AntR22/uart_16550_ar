-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.constants.all;

entity modem_controller is
  port(
    clk                                 : in std_logic; -- 300 MHz clock input
    rst                                 : in std_logic; -- master reset (MR in datasheet)
    
    i_modem_control_reg                 : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    i_cts_async                         : in std_logic;
    i_dcd_async                         : in std_logic;
    i_dsr_async                         : in std_logic;
    i_ri_async                          : in std_logic; 
    i_modem_status_reg                  : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);

    o_modem_status_intr                 : out std_logic;

    o_modem_status_reg                  : out std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    
    o_rts                               : out std_logic;
    o_dtr                               : out std_logic
  );
end modem_controller;

architecture modem_controller_rtl of modem_controller is
  signal s_cts                          : std_logic;
  signal s_dcd                          : std_logic;
  signal s_dsr                          : std_logic;
  signal s_ri                           : std_logic;
  signal s_cts_loop                     : std_logic;
  signal s_dsr_loop                     : std_logic;
  signal s_dcd_loop                     : std_logic;
  signal s_ri_loop                      : std_logic;
begin

  -- synchronise all async external signals
  u_sync_cts : entity work.sync_sl
  port map (
    clk => clk,
    i_sig => i_cts_async,
    o_sig => s_cts
  );

  u_sync_dcd : entity work.sync_sl
  port map (
    clk => clk,
    i_sig => i_dcd_async,
    o_sig => s_dcd
  );

  u_sync_dsr : entity work.sync_sl
  port map (
    clk => clk,
    i_sig => i_dsr_async,
    o_sig => s_dsr
  );

  u_sync_ri : entity work.sync_sl
  port map (
    clk => clk,
    i_sig => i_ri_async,
    o_sig => s_ri
  );

  loop_back_control : process (i_modem_control_reg, s_cts, s_dsr, s_ri, s_dcd)
  begin
    if i_modem_control_reg(C_LOOP_BIT) = '1' then
      s_cts_loop <= i_modem_control_reg(C_RTS_BIT);
      s_dsr_loop <= i_modem_control_reg(C_DTR_BIT);
      s_ri_loop <= '1';
      s_dcd_loop <= '1';
    else
      s_cts_loop <= s_cts;
      s_dsr_loop <= s_dsr;
      s_ri_loop <= s_ri;
      s_dcd_loop <= s_dcd;      
    end if;
  end process;

  modem_reg_control : process (clk)
  begin
    if rising_edge(clk) then
      -- reset of registers handled in reg map
      if i_modem_control_reg(C_LOOP_BIT) = '1' then
        o_dtr <= '1';
        o_rts <= '1';
      else
        o_rts <= not i_modem_control_reg(C_RTS_BIT);
        o_dtr <= not i_modem_control_reg(C_DTR_BIT);
      end if;

      -- write out the inverted signals to the register
      o_modem_status_reg(C_CTS_BIT) <= not s_cts_loop;
      o_modem_status_reg(C_DCD_BIT) <= not s_dcd_loop;
      o_modem_status_reg(C_DSR_BIT) <= not s_dsr_loop;
      o_modem_status_reg(C_RI_BIT) <= not s_ri_loop;
      o_modem_status_reg(C_DDCD_BIT downto C_DCTS_BIT) <= "0000";
      o_modem_status_intr <= '0';

      -- msr dcts = 0 only as this means its not been read by cpu
      -- if msr cts has changed then indicate, as they are inverted set if equal
      -- makign assumption that 'changed' can mean 0 to 1 and back to 0 again (so we still notify)
      if i_modem_status_reg(C_CTS_BIT) = s_cts_loop and i_modem_status_reg(C_DCTS_BIT) = '0' then
        o_modem_status_reg(C_DCTS_BIT) <= '1';
        o_modem_status_intr <= '1';
      end if;

      if i_modem_status_reg(C_DCD_BIT) = s_dcd_loop and i_modem_status_reg(C_DDCD_BIT) = '0' then
        o_modem_status_reg(C_DDCD_BIT) <= '1';
        o_modem_status_intr <= '1';
      end if;

      if i_modem_status_reg(C_DSR_BIT) = s_dsr_loop and i_modem_status_reg(C_DDSR_BIT) = '0' then
        o_modem_status_reg(C_DDSR_BIT) <= '1';
        o_modem_status_intr <= '1';
      end if;

      -- trailing edge detection only
      if i_modem_status_reg(C_RI_BIT) = s_ri_loop and i_modem_status_reg(C_TERI_BIT) = '0' and s_ri_loop = '1' then
        o_modem_status_reg(C_TERI_BIT) <= '1';
        o_modem_status_intr <= '1';
      end if;      

    end if;
  end process;


end modem_controller_rtl;
