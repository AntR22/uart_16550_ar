-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.constants.all;

entity uart_receiver is
  port (
    clk                    : in std_logic; -- 300 MHz clock input
    rst                    : in std_logic; -- master reset (MR in datasheet)
    i_16_baud              : in std_logic;
    i_s_in_async           : in std_logic;
    i_line_control_reg     : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    i_fifo_control_reg     : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    o_line_status_reg      : out std_logic_vector(C_LSR_RX_DATA_SIZE - 1 downto 0);
    o_receiver_line_status : out std_logic;
    o_received_data_avail  : out std_logic;
    o_char_timeout_indic   : out std_logic;
    o_received_buffer      : out std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    o_rx_ready             : out std_logic
  );
end uart_receiver;

architecture uart_receiver_rtl of uart_receiver is
  -- metastable serial signal
  signal s_serial_in : std_logic;

  -- deserial control
  signal s_shift_in       : std_logic;
  signal s_shift_in_value : std_logic;

  -- buses
  signal s_deserial_out  : std_logic_vector(C_DATA_BUS_WIDTH_IN - 1 downto 0);
  signal s_validate_out  : std_logic_vector(C_DATA_BUS_WIDTH_IN - 1 downto 0);
  signal s_fifo_data_out : std_logic_vector(C_DATA_BUS_WIDTH_IN - 1 downto 0);
  signal s_line_status   : std_logic_vector(C_LSR_RX_DATA_SIZE - 1 downto 0);

  -- fifo control
  signal s_fifo_full         : std_logic;
  signal s_fifo_empty        : std_logic;
  signal s_fifo_almost_empty : std_logic;
  signal s_fifo_rd_en        : std_logic;
  signal s_fifo_wr_en        : std_logic;
  signal s_fifo_rst          : std_logic;
  signal s_fifo_empty_limit  : unsigned(C_FIFO_LOG2_DEPTH - 1 downto 0);

  -- unused signals (to stop compiler complaining)
  signal s_fifo_full_limit : unsigned(C_FIFO_LOG2_DEPTH - 1 downto 0) := b"0000";
  signal s_fifo_debug_dump : std_logic                                := '0';

  -- rx_data validate error signal
  signal s_rx_out_err : std_logic;
  signal s_rx_in_err  : std_logic;

begin

  -- synchronise async external signal
  u_sync_s : entity work.sync_sl
    port map
    (
      clk   => clk,
      i_sig => i_s_in_async,
      o_sig => s_serial_in
    );

  -- rx error entering buffer if any of these are high (for fifo error tracking)
  s_rx_in_err <= s_validate_out(C_PARITY_ERR) or s_validate_out(C_FRAMING_ERR) or s_validate_out(C_BREAK_INTR);
  -- rx error exiting buffer if any of these are high
  s_rx_out_err <= s_fifo_data_out(C_PARITY_ERR) or s_fifo_data_out(C_FRAMING_ERR) or s_fifo_data_out(C_BREAK_INTR);

  u_rx_timing_and_control_module : entity work.rx_timing_control
    port map
    (
      clk                     => clk,
      rst                     => rst,
      i_16_baud               => i_16_baud,
      i_line_control_reg      => i_line_control_reg,
      i_fifo_control_reg      => i_fifo_control_reg,
      i_serial_in             => s_serial_in,
      i_rx_in_err             => s_rx_in_err,
      i_rx_out_err            => s_rx_out_err,
      o_line_status_reg       => s_line_status,
      o_received_data_avail   => o_received_data_avail,
      o_char_timeout_indic    => o_char_timeout_indic,
      o_rx_ready              => o_rx_ready,
      i_fifo_full             => s_fifo_full,
      i_fifo_empty            => s_fifo_empty,
      i_fifo_almost_empty     => s_fifo_almost_empty,
      o_fifo_empty_limit      => s_fifo_empty_limit,
      o_fifo_rd_en            => s_fifo_rd_en,
      o_fifo_wr_en            => s_fifo_wr_en,
      o_fifo_rst              => s_fifo_rst,
      o_serial_value_shift_in => s_shift_in_value,
      o_deserialiser_shift_in => s_shift_in
    );

  u_deserialiser_module : entity work.deserialiser
    port map
    (
      clk             => clk,
      rst             => rst,
      i_shift_in      => s_shift_in,
      i_serial_in     => s_shift_in_value,
      o_parrallel_out => s_deserial_out
    );

  u_rx_data_validate_module : entity work.rx_data_validate
    port map
    (
      i_data             => s_deserial_out,
      i_line_control_reg => i_line_control_reg,
      o_data             => s_validate_out
    );

  u_rx_fifo_module : entity work.fifo_sync
    generic map(
      G_DATA_WIDTH => C_DATA_BUS_WIDTH_IN,
      G_LOG2_DEPTH => C_FIFO_LOG2_DEPTH
    ) port map
    (
    clk            => clk,
    rst            => s_fifo_rst,
    i_data         => s_validate_out,
    i_wr_en        => s_fifo_wr_en,
    o_full         => s_fifo_full,
    o_almost_full  => open,
    o_wr_error     => open,
    o_almost_empty => s_fifo_almost_empty,
    o_empty        => s_fifo_empty,
    i_rd_en        => s_fifo_rd_en,
    o_rd_error     => open,
    o_data         => s_fifo_data_out,
    i_full_limit   => s_fifo_full_limit,
    i_empty_limit  => s_fifo_empty_limit,
    i_debug_dump   => s_fifo_debug_dump
    );

  -- receiver buffer is lower 8 bits in fifo data out (will be invalid data if user reads empty fifo)
  -- also need to control showing invalid data (from pointer wraparound when fifo empty)
  o_received_buffer <= s_fifo_data_out(C_DATA_MSB downto 0);
  u_fifo_out_control : process (s_fifo_data_out, s_fifo_empty, s_line_status(C_LSR_OE_ERR_BIT))
  begin
    if s_fifo_empty = '1' then
      o_line_status_reg(C_LSR_PE_BIT) <= '0';
      o_line_status_reg(C_LSR_FE_BIT) <= '0';
      o_line_status_reg(C_LSR_BI_BIT) <= '0';
      o_receiver_line_status <= '0';
    else
      o_line_status_reg(C_LSR_PE_BIT) <= s_fifo_data_out(C_PARITY_ERR);
      o_line_status_reg(C_LSR_FE_BIT) <= s_fifo_data_out(C_FRAMING_ERR);
      o_line_status_reg(C_LSR_BI_BIT) <= s_fifo_data_out(C_BREAK_INTR);
      o_receiver_line_status <= s_fifo_data_out(C_PARITY_ERR) or s_fifo_data_out(C_FRAMING_ERR) or s_fifo_data_out(C_BREAK_INTR) or s_line_status(C_LSR_OE_ERR_BIT);
    end if;
  end process;

  o_line_status_reg(C_LSR_OE_ERR_BIT) <= s_line_status(C_LSR_OE_ERR_BIT);
  o_line_status_reg(C_LSR_RX_ERR_BIT) <= s_line_status(C_LSR_RX_ERR_BIT);
  o_line_status_reg(C_LSR_DR_IND_BIT) <= s_line_status(C_LSR_DR_IND_BIT);

end uart_receiver_rtl;
