-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.constants.all;

entity uart_16550 is
  port (
    -- processor side
    clk : in std_logic; -- 300 MHz clock input
    rst : in std_logic; -- master reset (MR in datasheet)

    i_18MHz_strobe : in std_logic;
    i_d_in         : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- cpu data in
    i_addr         : in std_logic_vector(2 downto 0); -- AD2 to AD0
    i_rd           : in std_logic; -- cpu read
    i_wr           : in std_logic; -- cpu write

    o_d_out    : out std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- cpu data out
    o_rx_ready : out std_logic; -- behaviour depends on FCR3 (Non FIFO mode is ignored) 
    o_tx_ready : out std_logic; -- behaviour depends on FCR3 (Non FIFO mode is ignored)
    o_intr     : out std_logic; -- interrupt pin

    -- modem side
    i_s_in_async : in std_logic; -- modem serial in
    i_cts_async  : in std_logic; -- modem status clear to send (ready to exchange data)
    i_dcd_async  : in std_logic; -- data carrier detect, set by modem
    i_dsr_async  : in std_logic; -- data set ready, modem status 
    i_ri_async   : in std_logic; -- ring indicator ???? indicates telephone ringing signal detected???

    o_rts   : out std_logic; -- request to send, informs modem uart is ready to exchange data
    o_dtr   : out std_logic; -- informs modem that uart is ready to establish link
    o_s_out : out std_logic -- serial out
  );
end uart_16550;

architecture uart_16550_rtl of uart_16550 is

  -- read only register signals
  signal s_fifo_control     : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_modem_control    : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_interrupt_enable : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_line_control     : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_transmit_buffer  : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_div_latch        : std_logic_vector(C_DIVISOR_LATCH_SIZE - 1 downto 0);

  -- write only register signals
  signal s_receive_buffer : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);

  -- read and write register signals
  signal s_line_status : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_line_status_rx : std_logic_vector(5 downto 0);
  signal s_line_status_tx : std_logic_vector(1 downto 0);

  signal s_modem_status_wr : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_modem_status_rd : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);

  signal s_interrupt_ident    : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);

  -- non register signals
  signal s_8_baud  : std_logic;
  signal s_16_baud : std_logic;

  signal s_modem_status_intr : std_logic;

  signal s_transmit_hold_empty    : std_logic;
  signal s_receiver_line_status   : std_logic;
  signal s_received_data_avail    : std_logic;
  signal s_char_timeout_indicator : std_logic;

  signal s_new_tx_in_buffer : std_logic;

  signal s_ack_modem_intr       : std_logic;
  signal s_ack_line_status_intr : std_logic;
  signal s_ack_transmit_intr    : std_logic;

  signal s_s_in                 : std_logic;
  signal s_s_out                : std_logic;
begin

  s_line_status <= s_line_status_rx(C_RX_LSR_UPPER_BIT_RANGE + 1) & s_line_status_tx & s_line_status_rx(C_RX_LSR_UPPER_BIT_RANGE downto C_RX_LSR_LOWER_BIT_RANGE);

  u_register_map_module : entity work.uart_register_map
    port map
    (
      clk => clk,
      rst => rst,

      i_d_in => i_d_in,
      i_addr => i_addr,
      i_rd   => i_rd,
      i_wr   => i_wr,

      i_modem_status   => s_modem_status_wr,
      i_line_status    => s_line_status,
      i_receive_buf    => s_receive_buffer,
      i_interupt_ident => s_interrupt_ident,
      o_d_out          => o_d_out,

      o_modem_control    => s_modem_control,
      o_modem_status     => s_modem_status_rd,
      o_interrupt_en     => s_interrupt_enable,
      o_fifo_control     => s_fifo_control,
      o_line_control     => s_line_control,
      o_div_latch        => s_div_latch,
      o_transmit_hold    => s_transmit_buffer,
      o_new_tx_in_buffer => s_new_tx_in_buffer,
      o_ack_modem_intr => s_ack_modem_intr,
      o_ack_line_status_intr => s_ack_line_status_intr,
      o_ack_transmit_intr => s_ack_transmit_intr
    );

  u_baud_generator_module : entity work.baud_generator
    port map
    (
      clk             => clk,
      rst             => rst,
      i_18MHz_strobe  => i_18MHz_strobe,
      i_divisor_latch => s_div_latch,

      o_8_baud  => s_8_baud,
      o_16_baud => s_16_baud
    );

  loop_back_control : process (s_modem_control(C_LOOP_BIT), s_s_out, i_s_in_async)
  begin
    if s_modem_control(C_LOOP_BIT) = '1' then
      o_s_out <= '1';
      s_s_in <= s_s_out;
    else
      o_s_out <= s_s_out;
      s_s_in <= i_s_in_async;
    end if;
  end process;

  u_uart_transmitter_module : entity work.uart_transmitter
    port map
    (
      clk                      => clk,
      rst                      => rst,
      i_8_baud                 => s_8_baud,
      i_transmit_hold_reg      => s_transmit_buffer,
      i_new_char_tx            => s_new_tx_in_buffer,
      i_line_control_reg       => s_line_control,
      i_fifo_control_reg       => s_fifo_control,
      o_line_status_reg        => s_line_status_tx,
      o_tx_hold_reg_empty_intr => s_transmit_hold_empty,
      o_s_out                  => s_s_out,
      o_tx_ready               => o_tx_ready
    );

  u_uart_receiver_module : entity work.uart_receiver
    port map
    (
      clk          => clk,
      rst          => rst,
      i_16_baud    => s_16_baud,
      i_s_in_async => s_s_in,

      i_line_control_reg => s_line_control,
      i_fifo_control_reg => s_fifo_control,

      o_line_status_reg => s_line_status_rx,

      o_receiver_line_status => s_receiver_line_status,
      o_received_data_avail  => s_received_data_avail,
      o_char_timeout_indic   => s_char_timeout_indicator,
      o_received_buffer      => s_receive_buffer,
      o_rx_ready             => o_rx_ready
    );

  u_modem_controller_module : entity work.modem_controller
    port map
    (
      clk => clk,
      rst => rst,

      i_modem_control_reg => s_modem_control,
      i_modem_status_reg  => s_modem_status_rd,
      i_cts_async         => i_cts_async,
      i_dcd_async         => i_dcd_async,
      i_dsr_async         => i_dsr_async,
      i_ri_async          => i_ri_async,

      o_modem_status_intr => s_modem_status_intr,

      o_modem_status_reg => s_modem_status_wr,

      o_rts => o_rts,
      o_dtr => o_dtr
    );

  u_interrupt_controller : entity work.interrupt_controller
    port map
    (
      clk => clk,
      rst => rst,

      i_modem_status_intr       => s_modem_status_intr,
      i_transmit_hold_reg_empty => s_transmit_hold_empty,

      i_receiver_line_status => s_receiver_line_status,
      i_received_data_avail  => s_received_data_avail,
      i_char_timeout_indic   => s_char_timeout_indicator,

      i_ack_rda_intr => s_fifo_control(C_FCR_RX_POP_BIT), -- ack if poping data
      i_ack_modem_intr => s_ack_modem_intr,
      i_ack_line_status_intr => s_ack_line_status_intr,
      i_ack_transmit_intr => s_ack_transmit_intr,

      i_interrupt_en_reg    => s_interrupt_enable,
      o_interrupt_ident_reg => s_interrupt_ident,

      o_intr => o_intr
    );

end uart_16550_rtl;
