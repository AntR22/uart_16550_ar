-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.vhdl_utils.all;
use work.constants.all;

entity rx_timing_control is
  port(
    clk                                   : in std_logic; -- 300 MHz clock input
    rst                                   : in std_logic; -- master reset (MR in datasheet)
    
    i_16_baud                             : in std_logic;

    i_line_control_reg                    : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    i_fifo_control_reg                    : in std_logic_vector(C_REG_BUS_WIDTH - 1 downto 0);
    
    i_serial_in                           : in std_logic;

    i_rx_out_err                          : in std_logic;
    i_rx_in_err                           : in std_logic;

    o_line_status_reg                     : out std_logic_vector(C_LSR_RX_DATA_SIZE - 1 downto 0);

    o_received_data_avail                 : out std_logic;
    o_char_timeout_indic                  : out std_logic;

    o_rx_ready                            : out std_logic;

    -- fifo control
    i_fifo_full                           : in std_logic;
    i_fifo_empty                          : in std_logic;
    i_fifo_almost_empty                   : in std_logic;

    o_fifo_empty_limit                    : out unsigned(C_FIFO_LOG2_DEPTH - 1 downto 0);
    o_fifo_rd_en                          : out std_logic;
    o_fifo_wr_en                          : out std_logic;
    o_fifo_rst                            : out std_logic;

    -- deserialiser control
    o_serial_value_shift_in               : out std_logic;
    o_deserialiser_shift_in               : out std_logic
  );
end rx_timing_control;

architecture rx_timing_control_rtl of rx_timing_control is
  -- LCR signals
  signal s_num_of_char_bits               : std_logic_vector(C_MSB_NUMCHAR downto C_LSB_NUMCHAR);
  signal s_parity_bit_en                  : std_logic;
  signal s_parity_bit_en_vector           : std_logic_vector(0 downto 0);

  -- receiver state control
  type t_rx_state is (IDLE_RX, SHIFT_START, SHIFT_IN_RX, SHIFT_STOP);
  signal s_rx_state : t_rx_state;

  -- counter to 16 for 1 bit
  signal s_bit_baud_count                 : unsigned(4 - 1 downto 0);

  -- clk per bit thresholds
  constant C_CLK_PER_BIT_US               : unsigned := to_unsigned(C_CLK_PER_BIT, 4);
  constant C_CLK_BIT_THRESHOLD_US         : unsigned := to_unsigned(C_CLK_BIT_THRESHOLD, 4);

  -- counter for number of zeroes in bit being sampled
  signal s_sampled_zeroes                 : unsigned(4 - 1 downto 0);
  signal s_sampled_zeroes_since           : unsigned(4 - 1 downto 0);

  signal s_frame_bit_count                : unsigned(4 - 1 downto 0);
  signal s_frame_size                     : unsigned(4 - 1 downto 0);

  signal s_sampled_value                  : std_logic;

  -- edge detector
  signal previous_sample                  : std_logic;

  -- DMA and intr timeout
  signal s_timeout_counter                : unsigned(C_LOG2_TIMEOUT_BITS - 1 downto 0);
  signal s_timeout_threshold              : unsigned(C_LOG2_TIMEOUT_BITS - 1 downto 0);

  signal s_timeout                        : std_logic;

  signal s_line_status_reg                : std_logic_vector(C_LSR_RX_DATA_SIZE - 1 downto 0);

  -- fifo signals
  signal s_fifo_write                     : std_logic;
  signal s_fifo_read                      : std_logic;

  signal s_fifo_write_attempt             : std_logic;

  signal s_fifo_error_track_count         : unsigned(C_FIFO_LOG2_DEPTH - 1 downto 0);
begin

  o_fifo_wr_en <= s_fifo_write;
  o_fifo_rd_en <= s_fifo_read;

  s_num_of_char_bits <= i_line_control_reg(C_MSB_NUMCHAR downto C_LSB_NUMCHAR);
  s_parity_bit_en <= i_line_control_reg(C_PARITY_BIT_LCR);

  -- expected length of frames to be received (offset + char bits + parity)
  s_parity_bit_en_vector(0) <= s_parity_bit_en; 
  s_frame_size <= to_unsigned(5, s_frame_size'length) + unsigned(s_num_of_char_bits) + unsigned(s_parity_bit_en_vector) - 1;

  -- size * 4 * 16 = char size * num char * bauds per char = size * 64 (2 ** 6)
  -- 4 characters length timeout
  s_timeout_threshold <= s_frame_size & "000000";

  o_char_timeout_indic <= s_timeout;
  o_line_status_reg <= s_line_status_reg;

  u_timeout_control : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' or (s_fifo_read = '1' and s_timeout = '1') then
          -- reset on rst or reading whilst timeout high
        s_timeout_counter <= (others => '0');
        s_timeout <= '0';
      elsif s_timeout = '0' and (i_fifo_empty = '1' or (s_fifo_read = '1' or s_fifo_write = '1')) then
        -- if read or write whilst timeout off then reset count
        s_timeout_counter <= (others => '0');
      elsif s_timeout_counter >= s_timeout_threshold then
        -- timeout error
        s_timeout <= '1';
      elsif i_16_baud = '1' and s_timeout = '0' then
        -- count if timeout hasnt occured
        s_timeout_counter <= s_timeout_counter + 1;
      end if;
    end if;
  end process;
  
  u_rda_intr_control : process (clk)
  begin
    if rising_edge(clk) then
      -- if fifo limit is reached (inverted empty) send intr signal to interrupt controller
      if i_fifo_almost_empty = '0' then
        o_received_data_avail <= '1';
      else
        o_received_data_avail <= '0';
      end if;
    end if;
  end process;

  u_dma_gen : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        o_rx_ready <= '1';
      else
        if i_fifo_control_reg(C_FCR_DMA_MODE_BIT) = '0' then
          -- fifo not empty or something written this cc
          if i_fifo_empty = '0' or s_fifo_write = '1' then
            o_rx_ready <= '0';
          else
            o_rx_ready <= '1';
          end if; 
        else
          -- passed inverted threshold
          if i_fifo_almost_empty = '0' then
            o_rx_ready <= '0';
          -- passed timeout
          elsif s_timeout = '1' then
            o_rx_ready <= '0';
          elsif i_fifo_empty = '1' then
            -- only turns off when empty
            o_rx_ready <= '1';
          end if;
        end if;
      end if;
    end if;
  end process;

  u_line_status_gen : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        -- lsr reset handled in reg map 
        -- handle rst of error track state machine
        s_fifo_error_track_count <= (others => '0'); 
        s_line_status_reg <= (others => '0');
      else
    
        -- lsr data ready always just connected to fifo empty indicator
        s_line_status_reg(C_LSR_DR_IND_BIT) <= not i_fifo_empty;

        s_line_status_reg(C_LSR_OE_ERR_BIT) <= '0';

        -- tried to write and fifo full so we dropped packet and indicate OE err
        if i_fifo_full = '1' and s_fifo_write_attempt = '1' then
          -- this gets reset after writing 1s to FSR in reg map
          s_line_status_reg(C_LSR_OE_ERR_BIT) <= '1';
        end if;

        -- track elements in the fifo
        -- if we write and read err at same time then no change
        -- no write no read no change
        -- write and error, with no read then incr
        -- read and error with no write then decr
        if s_fifo_write = '1' and i_rx_in_err = '1' and s_fifo_read = '0' then
          s_fifo_error_track_count <= s_fifo_error_track_count + 1;
          s_line_status_reg(C_LSR_RX_ERR_BIT) <= '1';
        elsif s_fifo_read = '1' and i_rx_out_err = '1' and s_fifo_write = '0' then
          s_fifo_error_track_count <= s_fifo_error_track_count - 1;
          -- errors gone
          if s_fifo_error_track_count = to_unsigned(1, s_fifo_error_track_count'length) then
            s_line_status_reg(C_LSR_RX_ERR_BIT) <= '0';
          end if;
        end if;

      end if;
    end if;
  end process;

  -- FCR trig to empty limit (inverted)
  u_fifo_limit_control : process (i_fifo_control_reg(C_FCR_RX_TRIG_MSB downto C_FCR_RX_TRIG_LSB))
  begin
    if i_fifo_control_reg(C_FCR_RX_TRIG_MSB downto C_FCR_RX_TRIG_LSB) = "00" then
      o_fifo_empty_limit <= to_unsigned(1, o_fifo_empty_limit'length);
    elsif i_fifo_control_reg(C_FCR_RX_TRIG_MSB downto C_FCR_RX_TRIG_LSB) = "01" then
      o_fifo_empty_limit <= to_unsigned(4, o_fifo_empty_limit'length);
    elsif i_fifo_control_reg(C_FCR_RX_TRIG_MSB downto C_FCR_RX_TRIG_LSB) = "10" then
      o_fifo_empty_limit <= to_unsigned(8, o_fifo_empty_limit'length);
    else 
      o_fifo_empty_limit <= to_unsigned(14, o_fifo_empty_limit'length);
    end if;
  end process;
  
  -- read zero latency pass through for popping the fifo
  u_rx_fifo_control : process (rst, i_fifo_control_reg, i_fifo_empty)
  begin
    o_fifo_rst <= '0';
    s_fifo_read <= '0';
    if rst = '1' or i_fifo_control_reg(C_FCR_RX_CLR_BIT) = '1' then
      o_fifo_rst <= '1';
    end if;
      -- pop when empty nothing happens
    if i_fifo_control_reg(C_FCR_RX_POP_BIT) = '1' and i_fifo_empty = '0' then
      s_fifo_read <= '1';
    end if;
  end process;

  u_rx_in_control : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        s_rx_state <= IDLE_RX;
        s_bit_baud_count <= (others => '0');
        s_sampled_zeroes <= (others => '0');
        s_sampled_zeroes_since <= (others => '0');
        s_frame_bit_count <= (others => '0');
        previous_sample <= '1';
        o_serial_value_shift_in <= '1';
        s_sampled_value <= '1';
      elsif i_16_baud = '1' then

        -- take in previous sample and if we have counted to half a bit take the bit sample
        previous_sample <= i_serial_in;
        if s_bit_baud_count = C_CLK_BIT_THRESHOLD_US then
          s_sampled_value <= i_serial_in;
        end if;

        case s_rx_state is
          when IDLE_RX =>
            if previous_sample = '1' and i_serial_in = '0' then
              -- edge detected check start bit
              s_rx_state <= SHIFT_START;
              -- did one sample and found one zero
              s_sampled_zeroes <= to_unsigned(0, s_sampled_zeroes'length);
              s_bit_baud_count <= to_unsigned(0, s_bit_baud_count'length);
              s_sampled_zeroes_since <= to_unsigned(0, s_sampled_zeroes_since'length);
            end if;
          
          when SHIFT_START =>
            -- final sample
            if s_bit_baud_count = C_CLK_PER_BIT_US then
              s_bit_baud_count <= to_unsigned(0, s_bit_baud_count'length);
              s_sampled_zeroes <= to_unsigned(0, s_sampled_zeroes'length);  
              -- we are already passed threshold or this sample puts past threshold
              if (s_sampled_zeroes >= C_CLK_BIT_THRESHOLD) or
                (s_sampled_zeroes + 1 >= C_CLK_BIT_THRESHOLD and i_serial_in = '0') then 
                -- we detected a start bit 
                s_rx_state <= SHIFT_IN_RX;
                -- shift the start bit (0) in
                o_deserialiser_shift_in <= '1';
                o_serial_value_shift_in <= '0';
                s_sampled_zeroes_since <= (others => '0');
                s_frame_bit_count <= (others => '0');
              else
                -- didnt go past threshold but we might be in a new chain of zeroes
                if i_serial_in = '0' then
                  -- restart the start bit check with however many zeroes we have detetced in a row
                  s_bit_baud_count <= s_sampled_zeroes_since + 1;
                  s_sampled_zeroes <= s_sampled_zeroes_since + 1;
                  s_sampled_zeroes_since <= s_sampled_zeroes_since + 1;
                  s_rx_state <= SHIFT_START;
                else
                  -- this bit was a 1 so restart check
                  s_rx_state <= IDLE_RX;
                end if;
              end if;

            -- count what this sample was
            elsif i_serial_in = '0' then
              s_sampled_zeroes_since <= s_sampled_zeroes_since + 1;
              s_sampled_zeroes <= s_sampled_zeroes + 1;
              s_bit_baud_count <= s_bit_baud_count + 1;
            else
              s_sampled_zeroes_since <= to_unsigned(0, s_sampled_zeroes_since'length);
              s_bit_baud_count <= s_bit_baud_count + 1;
            end if;

          when SHIFT_IN_RX =>
            -- we have loaded in a full bit
            if s_bit_baud_count = C_CLK_PER_BIT_US then
              s_bit_baud_count <= to_unsigned(0, s_bit_baud_count'length);
              s_sampled_zeroes <= to_unsigned(0, s_sampled_zeroes'length);  
              
              -- shift in the value we sampled in the middle of the bit
              o_deserialiser_shift_in <= '1';
              o_serial_value_shift_in <= s_sampled_value;

              -- check if this was last bit in the frame
              if s_frame_bit_count = s_frame_size then
                -- move onto stop bit
                s_rx_state <= SHIFT_STOP;
                s_frame_bit_count <= (others => '0');
              else
                s_frame_bit_count <= s_frame_bit_count + 1;
              end if;
            else
              -- another sample of bit
              s_bit_baud_count <= s_bit_baud_count + 1;
            end if;

          when SHIFT_STOP =>
            if s_bit_baud_count = C_CLK_BIT_THRESHOLD_US then
              -- shift in this value now so its ready for write to fifo
              s_bit_baud_count <= s_bit_baud_count + 1;
              
              o_deserialiser_shift_in <= '1';
              o_serial_value_shift_in <= i_serial_in;

            elsif s_bit_baud_count = C_CLK_PER_BIT_US then
              s_bit_baud_count <= to_unsigned(0, s_bit_baud_count'length);
              s_sampled_zeroes <= to_unsigned(0, s_sampled_zeroes'length);  

              -- write value to fifo if not full 
              -- tell error handling we tried to write 
              s_fifo_write_attempt <= '1';        
              if i_fifo_full = '0' then
                s_fifo_write <= '1';    
              end if;

              if s_sampled_value = '1' then 
                -- we detected valid stop bit, go back to edge detect or start bit
                if previous_sample = '1' and i_serial_in = '0' then 
                  s_rx_state <= SHIFT_START;    
                  s_sampled_zeroes <= to_unsigned(0, s_sampled_zeroes'length);
                  s_bit_baud_count <= to_unsigned(0, s_bit_baud_count'length);
                  s_sampled_zeroes_since <= to_unsigned(0, s_sampled_zeroes_since'length);
                else
                  s_rx_state <= IDLE_RX;
                end if;
              else
                -- we didnt detect a stop bit and this is not a normal frame 
                -- resync by counting this zero as a start bit
                s_sampled_zeroes_since <= to_unsigned(0, s_sampled_zeroes'length);
                s_rx_state <= SHIFT_IN_RX;
              end if;

            else
              s_bit_baud_count <= s_bit_baud_count + 1;
            end if;

          when others =>
            s_rx_state <= IDLE_RX;
            s_bit_baud_count <= (others => '0');
            s_sampled_zeroes <= (others => '0');
            s_sampled_zeroes_since <= (others => '0');
            s_frame_bit_count <= (others => '0');
            previous_sample <= '1';
        end case;
      else
        -- all signals are only pulsed for one cc to prevent multi read/write due to slower baud clk
        o_deserialiser_shift_in <= '0';
        o_serial_value_shift_in <= '1';
        s_fifo_write <= '0';
        s_fifo_write_attempt <= '0';
      end if;
    end if;
  end process;

end rx_timing_control_rtl;
