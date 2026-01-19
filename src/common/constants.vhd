-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package constants is
  constant C_REG_BUS_WIDTH      : integer := 8;
  constant C_DATA_BUS_WIDTH_IN  : integer := 11; -- 1 start, 8 char, 1 parity, 1 stop
  constant C_DATA_BUS_WIDTH_OUT : integer := 11; -- 5-8 char LSB aligned, 3 error bits
  constant C_FIFO_LOG2_DEPTH    : integer := 4;
  constant C_DATA_BUS_WIDTH_TX  : integer := 12;

  -- interrupt control constants
  constant C_IER_ERBFI_BIT   : integer := 0;
  constant C_IER_ETBEI_BIT   : integer := 1;
  constant C_IER_ELSI_BIT    : integer := 2;
  constant C_IER_EDSSI_BIT   : integer := 3;
  constant C_IIR_INTR_BIT    : integer := 0;
  constant C_IIR_ID_2BIT     : integer := 3;
  constant C_IIR_ZERO_BIT1   : integer := 4;
  constant C_IIR_ZERO_BIT2   : integer := 5;
  constant C_IIR_FIFOEN_BIT1 : integer := 6;
  constant C_IIR_FIFOEN_BIT2 : integer := 7;

  -- modem control constants
  constant C_DTR_BIT  : integer := 0;
  constant C_RTS_BIT  : integer := 1;
  constant C_CTS_BIT  : integer := 4;
  constant C_DSR_BIT  : integer := 5;
  constant C_RI_BIT   : integer := 6;
  constant C_DCD_BIT  : integer := 7;
  constant C_DCTS_BIT : integer := 0;
  constant C_DDSR_BIT : integer := 1;
  constant C_TERI_BIT : integer := 2;
  constant C_DDCD_BIT : integer := 3;
  constant C_LOOP_BIT : integer := 4;

  -- rx data validate
  constant C_LSB_NUMCHAR    : integer                      := 0;
  constant C_MSB_NUMCHAR    : integer                      := 1;
  constant C_STOP_BIT_LCR   : integer                      := 2;
  constant C_PARITY_BIT_LCR : integer                      := 3;
  constant C_PARITY_SEL_BIT : integer                      := 4;
  constant C_STICKY_BIT     : integer                      := 5;
  constant C_BRK_CNTRL_BIT  : integer                      := 6;
  constant C_DATA_MSB       : integer                      := C_DATA_BUS_WIDTH_OUT - 4;
  constant C_PARITY_ERR     : integer                      := C_DATA_BUS_WIDTH_OUT - 3;
  constant C_FRAMING_ERR    : integer                      := C_DATA_BUS_WIDTH_OUT - 2;
  constant C_BREAK_INTR     : integer                      := C_DATA_BUS_WIDTH_OUT - 1;
  constant C_STOP_BIT       : integer                      := C_DATA_BUS_WIDTH_IN - 1;
  constant C_PARITY_BIT     : integer                      := C_DATA_BUS_WIDTH_IN - 2;
  constant C_CHAR_MSB       : integer                      := C_DATA_BUS_WIDTH_IN - 3;
  constant C_CHAR_5         : std_logic_vector(1 downto 0) := b"00";
  constant C_CHAR_5_LSB     : integer                      := C_DATA_BUS_WIDTH_IN - 7;
  constant C_CHAR_6         : std_logic_vector(1 downto 0) := b"01";
  constant C_CHAR_6_LSB     : integer                      := C_DATA_BUS_WIDTH_IN - 8;
  constant C_CHAR_7         : std_logic_vector(1 downto 0) := b"10";
  constant C_CHAR_7_LSB     : integer                      := C_DATA_BUS_WIDTH_IN - 9;
  constant C_CHAR_8         : std_logic_vector(1 downto 0) := b"11";
  constant C_CHAR_8_LSB     : integer                      := C_DATA_BUS_WIDTH_IN - 10;

  -- rx timing
  constant C_LOG2_TIMEOUT_BITS : integer := 10;

  constant C_LSR_RX_DATA_SIZE  : integer := 6;
  constant C_LSR_DR_IND_BIT    : integer := 0;
  constant C_LSR_OE_ERR_BIT    : integer := 1;
  constant C_LSR_RX_ERR_BIT    : integer := 5; -- its bit 7 but no tx bits present (shifted later) 
  constant C_FCR_RX_CLR_BIT    : integer := 1;
  constant C_FCR_DMA_MODE_BIT  : integer := 3;
  constant C_FCR_RX_POP_BIT    : integer := 4;
  constant C_FCR_RX_TRIG_LSB   : integer := 6;
  constant C_FCR_RX_TRIG_MSB   : integer := 7;
  constant C_CLK_PER_BIT       : integer := 15;
  constant C_CLK_BIT_THRESHOLD : integer := 8;

  -- receiver
  constant C_LSR_PE_BIT : integer := 2;
  constant C_LSR_FE_BIT : integer := 3;
  constant C_LSR_BI_BIT : integer := 4;

  -- uart
  constant C_DIVISOR_LATCH_SIZE     : integer := 16;
  constant C_FCR_CLR_THRE_BIT       : integer := 5;
  constant C_RX_LSR_LOWER_BIT_RANGE : integer := 0;
  constant C_RX_LSR_UPPER_BIT_RANGE : integer := 4;

  -- tx timing
  constant C_LOG2_DATA_BUS_OUT : integer  := 4; -- using nbits(C_DATA_BUS_WIDTH_TX) didnt work
  constant C_LSR_TX_DATA_SIZE  : integer  := 2;
  constant C_LSR_THRE_BIT      : integer  := 0;
  constant C_LSR_TEMT_BIT      : integer  := 1;
  constant C_FCR_TX_CLR_BIT    : integer  := 2;
  constant C_CLK_PER_BIT_TX    : integer  := 7;
  constant C_CLK_PER_15BIT     : integer  := 11;
  constant C_CLK_PER_2BIT      : integer  := 15;
  constant C_LOG2_CLK_PER_BIT  : integer  := 4;
  constant C_FRAME_SIZE_OFFSET : unsigned := to_unsigned(5, C_LOG2_DATA_BUS_OUT); -- frame offset 5
  constant C_CLK_PER_BIT_US    : unsigned := to_unsigned(C_CLK_PER_BIT, C_LOG2_CLK_PER_BIT);
  constant C_CLK_PER_15BIT_US  : unsigned := to_unsigned(C_CLK_PER_15BIT, C_LOG2_CLK_PER_BIT);
  constant C_CLK_PER_2BIT_US   : unsigned := to_unsigned(C_CLK_PER_2BIT, C_LOG2_CLK_PER_BIT);

  -- tx format
  constant C_START_BIT           : integer := 0;
  constant C_CHAR_LSB            : integer := 1;
  constant C_CHAR_5_MSB          : integer := 5;
  constant C_CHAR_6_MSB          : integer := 6;
  constant C_CHAR_7_MSB          : integer := 7;
  constant C_CHAR_8_MSB          : integer := 8;
  constant C_PARITY_BIT_INCR_LCR : integer := 1;
  constant C_BIT_SHIFT_OUT       : integer := 0;

  -- reg map
  constant C_DLAB_BIT         : integer := 7;
  constant C_LSR_RX_ERROR_BIT : integer := 7;

  -- register addresses
  constant C_RBR_ADDR : std_logic_vector(2 downto 0) := b"000";
  constant C_THR_ADDR : std_logic_vector(2 downto 0) := b"000";
  constant C_DLL_ADDR : std_logic_vector(2 downto 0) := b"000";
  constant C_DLM_ADDR : std_logic_vector(2 downto 0) := b"001";
  constant C_IER_ADDR : std_logic_vector(2 downto 0) := b"001";
  constant C_IIR_ADDR : std_logic_vector(2 downto 0) := b"010";
  constant C_LCR_ADDR : std_logic_vector(2 downto 0) := b"011";
  constant C_MCR_ADDR : std_logic_vector(2 downto 0) := b"100";
  constant C_LSR_ADDR : std_logic_vector(2 downto 0) := b"101";
  constant C_MSR_ADDR : std_logic_vector(2 downto 0) := b"110";
  constant C_FCR_ADDR : std_logic_vector(2 downto 0) := b"010";
  constant C_SCR_ADDR : std_logic_vector(2 downto 0) := b"111";
end constants;

package body constants is
end constants;
