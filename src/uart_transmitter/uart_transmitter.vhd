-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.constants.all;

entity uart_transmitter is
  port(
    clk                                   : in std_logic; -- 300 MHz clock input
    rst                                   : in std_logic; -- master reset (MR in datasheet)
    
    i_8_baud                              : in std_logic;
    i_transmit_hold_reg                   : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);

    i_new_char_tx                         : in std_logic;

    i_line_control_reg                    : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    i_fifo_control_reg                    : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    
    o_line_status_reg                     : out std_logic_vector(C_LSR_TX_DATA_SIZE - 1 downto 0);

    o_tx_hold_reg_empty_intr              : out std_logic;

    o_s_out                               : out std_logic;
    o_tx_ready                            : out std_logic    
  );
end uart_transmitter;

architecture uart_transmitter_rtl of uart_transmitter is
  -- fifo signals
  signal s_fifo_wr_en                     : std_logic := '0';
  signal s_fifo_full                      : std_logic;
  signal s_fifo_empty                     : std_logic;
  signal s_fifo_rd_en                     : std_logic := '0';
  signal s_fifo_data_out                  : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_format_out_serial_in           : std_logic_vector(C_DATA_BUS_WIDTH_TX - 1 downto 0);
  signal s_fifo_rst                       : std_logic;

  -- unused signals (to stop compiler complaining)
  signal s_fifo_full_limit                : unsigned(C_FIFO_LOG2_DEPTH - 1 downto 0) := b"0000";
  signal s_fifo_empty_limit               : unsigned(C_FIFO_LOG2_DEPTH - 1 downto 0) := b"0000";
  signal s_fifo_debug_dump                : std_logic := '0';

  -- serialiser signals
  signal s_serialiser_rd_en               : std_logic := '0';
  signal s_serialiser_wr_out_en           : std_logic := '0';
begin

  u_tx_timing_and_control_module : entity work.tx_timing_control
  port map (
    clk => clk,
    rst => rst,
    i_8_baud => i_8_baud,
    i_new_char_tx => i_new_char_tx,
    i_line_control_reg => i_line_control_reg,
    i_fifo_control_reg => i_fifo_control_reg,
    o_line_status_reg => o_line_status_reg,
    o_tx_hold_reg_empty_intr => o_tx_hold_reg_empty_intr,
    o_tx_ready => o_tx_ready,
    i_fifo_full => s_fifo_full,
    i_fifo_empty => s_fifo_empty,
    o_fifo_rd_en => s_fifo_rd_en,
    o_fifo_wr_en => s_fifo_wr_en,
    o_fifo_reset => s_fifo_rst,
    o_serialiser_rd_en => s_serialiser_rd_en,
    o_serialiser_wr_out => s_serialiser_wr_out_en
  );

  u_tx_fifo_module : entity work.fifo_sync
  generic map (
    G_DATA_WIDTH => C_REG_BUS_WIDTH,
    G_LOG2_DEPTH => C_FIFO_LOG2_DEPTH
  ) port map (
    clk => clk,
    rst => s_fifo_rst,
    i_data => i_transmit_hold_reg,
    i_wr_en => s_fifo_wr_en,
    o_full => s_fifo_full,
    o_almost_full => open,
    o_wr_error => open,
    o_almost_empty => open,
    o_empty => s_fifo_empty,
    i_rd_en => s_fifo_rd_en,
    o_rd_error => open,
    o_data => s_fifo_data_out,
    i_full_limit => s_fifo_full_limit,
    i_empty_limit => s_fifo_empty_limit,
    i_debug_dump => s_fifo_debug_dump
  );

  u_tx_data_format_module : entity work.tx_data_format
  port map (
    i_data => s_fifo_data_out,
    i_line_control_reg => i_line_control_reg,
    o_data => s_format_out_serial_in
  );
  
  u_serialiser_module : entity work.serialiser
  port map (
    clk => clk,
    rst => rst,
    parrallel_in => s_format_out_serial_in,
    i_wr_en => s_serialiser_rd_en,
    i_wr_s_out_en => s_serialiser_wr_out_en,
    o_s_out => o_s_out
  );

end uart_transmitter_rtl;
