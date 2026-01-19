-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.vhdl_utils.all;
use work.constants.all;

entity tx_timing_control is
  port(
    clk                                   : in std_logic; -- 300 MHz clock input
    rst                                   : in std_logic; -- master reset (MR in datasheet)
    
    i_8_baud                              : in std_logic;
    i_new_char_tx                         : in std_logic;

    i_line_control_reg                    : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    i_fifo_control_reg                    : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    
    o_line_status_reg                     : out std_logic_vector(C_LSR_TX_DATA_SIZE - 1 downto 0);

    o_tx_hold_reg_empty_intr              : out std_logic;

    o_tx_ready                            : out std_logic;

    -- fifo control
    i_fifo_full                           : in std_logic;
    i_fifo_empty                          : in std_logic;

    o_fifo_rd_en                          : out std_logic;
    o_fifo_wr_en                          : out std_logic;

    o_fifo_reset                          : out std_logic;

    -- serialiser control
    o_serialiser_rd_en                    : out std_logic;
    o_serialiser_wr_out                   : out std_logic
  );
end tx_timing_control;

architecture tx_timing_control_rtl of tx_timing_control is
  -- LCR signals
  signal s_num_of_char_bits               : std_logic_vector(1 downto 0);
  signal s_num_of_stop_bits               : std_logic;
  signal s_parity_bit_en                  : std_logic;
  signal s_parity_bit_en_vector           : std_logic_vector(0 downto 0);

  -- tx signals
  type t_tx_state is (IDLE_TX, START_SHIFT_OUT_TX, SHIFT_OUT_TX, SHIFT_OUT_STOP1, SHIFT_OUT_STOP15, SHIFT_OUT_STOP2);
  signal s_tx_state : t_tx_state;

  signal s_bit_baud_count                 : unsigned(C_LOG2_CLK_PER_BIT - 1 downto 0);
  signal s_frame_size                     : unsigned(C_LOG2_DATA_BUS_OUT - 1 downto 0);
  signal s_frame_bit_count                : unsigned(C_LOG2_DATA_BUS_OUT - 1 downto 0);

begin
  s_num_of_char_bits <= i_line_control_reg(C_MSB_NUMCHAR downto C_LSB_NUMCHAR);
  s_num_of_stop_bits <= i_line_control_reg(C_STOP_BIT_LCR);
  s_parity_bit_en <= i_line_control_reg(C_PARITY_BIT_LCR);

  -- num bits to shift out (not including stop)
  s_parity_bit_en_vector(0) <= s_parity_bit_en; 
  s_frame_size <= C_FRAME_SIZE_OFFSET + unsigned(s_num_of_char_bits) + unsigned(s_parity_bit_en_vector);

  -- status and dma handling
  u_line_status_dma_gen : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then 
        o_tx_ready <= '1';
        -- lsr reset handled in reg map
      else
        -- fifo empty and nothing is coming in on this cc
        if i_fifo_empty = '1' and i_new_char_tx = '0' then
          -- intr and indicate nothing in transmit hold reg 
          o_tx_hold_reg_empty_intr <= '1';
          o_line_status_reg(C_LSR_THRE_BIT) <= '1';
        else
          o_tx_hold_reg_empty_intr <= '0';
          o_line_status_reg(C_LSR_THRE_BIT) <= '0';
        end if;

        -- no char being txed
        if i_fifo_empty = '1' and s_tx_state = IDLE_TX then
          -- goes low no matter the dma mode
          o_line_status_reg(C_LSR_TEMT_BIT) <= '1';
          o_tx_ready <= '0';
        else
          o_line_status_reg(C_LSR_TEMT_BIT) <= '0';
        end if;

        -- now full fifo so tx not ready
        if i_fifo_full = '1' and i_fifo_control_reg(C_FCR_DMA_MODE_BIT) = '1' then
          -- dma mode 1, tx goes inactive if full
          o_tx_ready <= '1';
        elsif i_fifo_control_reg(C_FCR_DMA_MODE_BIT) = '0' and i_fifo_empty /= '1' then
          -- dma mode 0, tx goes inactive if not empty
          o_tx_ready <= '1';
        end if;
      end if;
    end if;
  end process;

  -- fifo write enable pass through only if fifo not full
  -- fifo reset clear and FCR2 clear
  u_tx_fifocontrol : process (rst, i_new_char_tx, i_fifo_full, i_fifo_control_reg(C_FCR_TX_CLR_BIT))
  begin
    o_fifo_wr_en <= '0';
    o_fifo_reset <= '0';
    if rst = '1' or i_fifo_control_reg(C_FCR_TX_CLR_BIT) = '1' then
      o_fifo_reset <= '1';

    elsif i_new_char_tx = '1' and i_fifo_full = '0' then
      -- allow write to fifo if its not full
      o_fifo_wr_en <= '1';
    end if;
  end process;

  u_tx_out_control : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then 
        o_serialiser_rd_en <= '0';
        o_fifo_rd_en <= '0';
        s_tx_state <= IDLE_TX;
        s_bit_baud_count <= (others => '0');
        s_frame_bit_count <= (others => '0');

      -- if i_8_baud is equal to 1 (as baud is a one cc pulse high clk)
      elsif i_8_baud = '1' then
        case s_tx_state is
          when IDLE_TX =>
            if i_fifo_empty = '0' then 
              -- we have stuff that needs to be transmitted, read top value off fifo and process
              -- read the value into the serialiser
              -- next value is already on output of fifo
              o_serialiser_rd_en <= '1';
              s_tx_state <= START_SHIFT_OUT_TX;
            else
              -- do nothing if nothing to tx
              s_tx_state <= IDLE_TX;
            end if;
          when START_SHIFT_OUT_TX =>
            -- value is in serialiser, pop fifo and disable serial rd en + format en
            o_fifo_rd_en <= '1';
            o_serialiser_rd_en <= '0';
            s_tx_state <= SHIFT_OUT_TX;
            -- value has been written out for one 8baud as well
            s_bit_baud_count <= s_bit_baud_count + 1;
          when SHIFT_OUT_TX =>
            s_bit_baud_count <= s_bit_baud_count + 1;
            -- we have finished the bit
            if s_bit_baud_count = C_CLK_PER_BIT_TX then
              s_bit_baud_count <= (others => '0');
              o_serialiser_wr_out <= '1';
              s_frame_bit_count <= s_frame_bit_count + 1;
              -- we have finished the frame (char + opt parity)
              if s_frame_bit_count = s_frame_size then
                s_frame_bit_count <= (others => '0');
                -- start the stop bit count
                s_bit_baud_count <= to_unsigned(1, s_bit_baud_count'length);
                -- choose stop bit gen state
                if s_num_of_char_bits = C_CHAR_5 and s_num_of_stop_bits = '1' then
                  s_tx_state <= SHIFT_OUT_STOP15;
                elsif s_num_of_stop_bits = '0' then
                  s_tx_state <= SHIFT_OUT_STOP1;
                else 
                  s_tx_state <= SHIFT_OUT_STOP2;
                end if; 
              end if;
            end if;

          -- we already began writing out the stop bit previously
          when SHIFT_OUT_STOP1 =>
            s_bit_baud_count <= s_bit_baud_count + 1;
            -- finished bit
            if s_bit_baud_count = C_CLK_PER_BIT_TX then
              s_bit_baud_count <= (others => '0');
              s_tx_state <= IDLE_TX;
            end if;

          when SHIFT_OUT_STOP15 =>
            s_bit_baud_count <= s_bit_baud_count + 1;
            -- finished 1.5 bits
            if s_bit_baud_count = C_CLK_PER_15BIT_US then
              s_bit_baud_count <= (others => '0');
              s_tx_state <= IDLE_TX;
            end if;

          when SHIFT_OUT_STOP2 =>
            s_bit_baud_count <= s_bit_baud_count + 1;
            -- finished 2 bits
            if s_bit_baud_count = C_CLK_PER_2BIT_US then
              s_bit_baud_count <= (others => '0');
              s_tx_state <= IDLE_TX;
            end if;

          when others =>
            -- to recover from random state bit change
            o_serialiser_rd_en <= '0';
            o_fifo_rd_en <= '0';
            s_tx_state <= IDLE_TX;
            s_bit_baud_count <= (others => '0');
            s_frame_bit_count <= (others => '0');
        end case;
      else
        -- put the fifo rd en and serialiser rd enable down straight away (only pulsed on baud to prevent multiread)
        o_serialiser_rd_en <= '0';
        o_fifo_rd_en <= '0';
        o_serialiser_wr_out <= '0';
      end if;
    end if;
  end process;

end tx_timing_control_rtl;
