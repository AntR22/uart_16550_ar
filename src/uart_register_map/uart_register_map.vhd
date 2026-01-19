-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.constants.all;

entity uart_register_map is
  port (
    clk              : in std_logic; -- 300 MHz clock input
    rst              : in std_logic; -- master reset (MR in datasheet)
    i_d_in           : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- cpu data in
    i_addr           : in std_logic_vector(3 - 1 downto 0); -- AD2 to AD0
    i_rd             : in std_logic; -- cpu read
    i_wr             : in std_logic; -- cpu write
    o_d_out          : out std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- cpu data out
    i_modem_status   : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- MSR, constant write so no en
    i_line_status    : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- LSR
    i_receive_buf    : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- RBR
    i_interupt_ident : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- IIR

    o_modem_control        : out std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- MCR
    o_modem_status         : out std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- MSR
    o_interrupt_en         : out std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- IER
    o_fifo_control         : out std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- FCR
    o_line_control         : out std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- LCR
    o_div_latch            : out std_logic_vector(C_DIVISOR_LATCH_SIZE - 1 downto 0); -- DLM + DLL
    o_transmit_hold        : out std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0); -- THR
    o_new_tx_in_buffer     : out std_logic := '0';
    o_ack_modem_intr       : out std_logic := '0';
    o_ack_line_status_intr : out std_logic := '0';
    o_ack_transmit_intr    : out std_logic := '0'
  );
end uart_register_map;

architecture uart_register_map_rtl of uart_register_map is
  -- register signals
  signal s_fifo_control_reg     : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_modem_control_reg    : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_interrupt_enable_reg : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_line_control_reg     : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_div_latch_lower_reg  : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_div_latch_upper_reg  : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_modem_status_reg     : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_line_status_reg      : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_interrupt_ident_reg  : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
  signal s_scratch_reg          : std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
begin

  -- read just put whatever is in the registers on that cc on the bus
  d_bus_read_control : process (clk)
  begin
    if rising_edge(clk) then
      if i_rd = '1' then
        case (i_addr) is
          when C_RBR_ADDR =>
            -- check dlab bit
            if s_line_control_reg(C_DLAB_BIT) = '1' then
              o_d_out <= s_div_latch_lower_reg;
            else
              -- read is connected to fifo output (and is first word fallthrough so just pass it out)
              -- value wont be popped so do nothing else
              o_d_out <= i_receive_buf;
            end if;
          when C_IER_ADDR =>
            -- check dlab bit
            if s_line_control_reg(C_DLAB_BIT) = '1' then
              o_d_out <= s_div_latch_upper_reg;
            else
              o_d_out <= s_interrupt_enable_reg;
            end if;
          when C_IIR_ADDR =>
            o_d_out <= s_interrupt_ident_reg;
          when C_LCR_ADDR =>
            o_d_out <= s_line_control_reg;
          when C_MCR_ADDR =>
            o_d_out <= s_modem_control_reg;
          when C_LSR_ADDR =>
            o_d_out <= s_line_status_reg;
          when C_MSR_ADDR =>
            o_d_out <= s_modem_status_reg;
          when C_SCR_ADDR =>
            o_d_out <= s_scratch_reg;
          when others =>
            o_d_out <= "00000000";
        end case;
      end if;
    end if;
  end process;

  -- internal signals just read combinationally whatever is in the registers
  o_modem_status   <= s_modem_status_reg;
  o_interrupt_en   <= s_interrupt_enable_reg;
  o_line_control   <= s_line_control_reg;
  s_interrupt_ident_reg <= i_interupt_ident;
  o_div_latch      <= s_div_latch_upper_reg & s_div_latch_lower_reg;
  o_modem_control  <= s_modem_control_reg;
  o_fifo_control   <= s_fifo_control_reg;

  -- set new tx in buffer when sopmething is being written to tx buffer
  -- routed to more logic which checks if fifo is full before writing
  -- if fifo full there will be no write
  -- also pass through d_in to transmit hold output so it goes to fifo without 1 cycle latency
  u_new_tx_indicator : process (i_addr, i_wr, i_d_in, s_line_control_reg(C_DLAB_BIT), s_fifo_control_reg(C_FCR_CLR_THRE_BIT))
  begin
    o_new_tx_in_buffer <= '0';
    o_ack_transmit_intr <= s_fifo_control_reg(C_FCR_CLR_THRE_BIT);
    if i_wr = '1' and i_addr = C_THR_ADDR and s_line_control_reg(C_DLAB_BIT) = '0' then
      o_new_tx_in_buffer <= '1';
      o_ack_transmit_intr <= '1';
      o_transmit_hold <= i_d_in;
    end if;
  end process;

  -- cpu write only registers
  d_bus_write_control : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        s_interrupt_enable_reg <= (others => '0');
        s_line_control_reg     <= (others => '0');
        s_modem_control_reg    <= (others => '0');
        s_scratch_reg          <= (others => '0');
      elsif i_wr = '1' then
        case (i_addr) is
          when C_DLL_ADDR =>
            -- check dlab bit
            if s_line_control_reg(C_DLAB_BIT) = '1' then
              s_div_latch_lower_reg <= i_d_in;
            end if;
          when C_IER_ADDR =>
            -- check dlab bit
            if s_line_control_reg(C_DLAB_BIT) = '1' then
              s_div_latch_upper_reg <= i_d_in;
            else
              s_interrupt_enable_reg <= i_d_in;
            end if;
          when C_LCR_ADDR =>
            s_line_control_reg <= i_d_in;
          when C_MCR_ADDR =>
            s_modem_control_reg <= i_d_in;
          when C_SCR_ADDR =>
            s_scratch_reg <= i_d_in;
          when others =>
            null;
        end case;
      end if;
    end if;
  end process;

  fifo_control_register_control : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        s_fifo_control_reg <= (others => '0');
      elsif i_wr = '1' then
        if i_addr = C_FCR_ADDR then
          s_fifo_control_reg <= i_d_in;
        end if;
      else
        -- self clearing if nothings being written to it
        s_fifo_control_reg(C_FCR_RX_POP_BIT)   <= '0';
        s_fifo_control_reg(C_FCR_RX_CLR_BIT)   <= '0';
        s_fifo_control_reg(C_FCR_TX_CLR_BIT)   <= '0';
        s_fifo_control_reg(C_FCR_CLR_THRE_BIT) <= '0';
      end if;
    end if;
  end process;

  line_status_register_control : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        -- reset highest precedence
        s_line_status_reg <= "01100000";
      else
        -- write lsr
        s_line_status_reg(C_LSR_RX_ERROR_BIT - 1 downto C_LSR_OE_ERR_BIT + 1) <= i_line_status(C_LSR_RX_ERROR_BIT - 1 downto C_LSR_OE_ERR_BIT + 1);
        s_line_status_reg(C_LSR_DR_IND_BIT) <= i_line_status(C_LSR_DR_IND_BIT);
        o_ack_line_status_intr <= '0';

        if i_wr = '1' and i_addr = C_LSR_ADDR then
          -- cpu writing to lsr acks OE and err bit 7
          s_line_status_reg(C_LSR_RX_ERROR_BIT) <= '0';
          s_line_status_reg(C_LSR_OE_ERR_BIT) <= '0';
          o_ack_line_status_intr <= '1';
        end if;

        -- internal writes take precedence over acks
        if i_line_status(C_LSR_OE_ERR_BIT) = '1' then
          s_line_status_reg(C_LSR_OE_ERR_BIT) <= '1';
        end if;

        if i_line_status(C_LSR_RX_ERROR_BIT) = '1' then
          s_line_status_reg(C_LSR_RX_ERROR_BIT) <= '1';
        end if;

      end if;
    end if;
  end process;

  modem_status_register_control : process (clk)
  begin
    if rising_edge(clk) then
      -- modem status cts, dcd, ri and dsr passed straight through and unaffected by reset or cpu writes
      s_modem_status_reg(C_DCD_BIT downto C_CTS_BIT) <= i_modem_status(C_DCD_BIT downto C_CTS_BIT);
      if rst = '1' then
        s_modem_status_reg(C_DDCD_BIT downto C_DCTS_BIT) <= (others => '0');
      else
        o_ack_modem_intr <= '0';
        if i_wr = '1' and i_addr = C_MSR_ADDR then
          -- write clear all bits
          o_ack_modem_intr <= '1';
          s_modem_status_reg(C_DDCD_BIT downto C_DCTS_BIT) <= "0000";
        end if;

        -- internal write precedence
        if i_modem_status(C_DCTS_BIT) = '1' then
          s_modem_status_reg(C_DCTS_BIT) <= '1';
        end if;

        if i_modem_status(C_DDCD_BIT) = '1' then
          s_modem_status_reg(C_DDCD_BIT) <= '1';
        end if;

        if i_modem_status(C_DDSR_BIT) = '1' then
          s_modem_status_reg(C_DDSR_BIT) <= '1';
        end if;

        if i_modem_status(C_TERI_BIT) = '1' then
          s_modem_status_reg(C_TERI_BIT) <= '1';
        end if;

      end if;
    end if;
  end process;

end uart_register_map_rtl;
