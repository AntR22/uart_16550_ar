-- Header removed by IW

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.vhdl_utils.all;

entity fifo_sync is
  generic (
    G_DATA_WIDTH    : integer := 16;       -- Input / Output data width
    G_LOG2_DEPTH    : integer := 2;        -- log2( Memory Depth )

    -- RAM styles:
    -- Xilinx: "block", "distributed", "registers" or "uram"
    G_RAM_STYLE     : string := "distributed"
    -- assert here?
    );
  port (
    -- Clock and Reset signals
    clk             : in std_logic;
    rst             : in std_logic;

    -- Write ports
    i_data          : in  std_logic_vector(G_DATA_WIDTH - 1 downto 0);
    i_wr_en         : in  std_logic;
    o_full          : out std_logic;
    o_almost_full   : out std_logic;
    o_wr_error      : out std_logic;

    -- Read ports
    o_almost_empty  : out std_logic;
    o_empty         : out std_logic;
    i_rd_en         : in  std_logic;
    o_data          : out std_logic_vector(G_DATA_WIDTH - 1 downto 0);
    o_rd_error      : out std_logic;

    -- Config
    i_full_limit    : in unsigned(G_LOG2_DEPTH - 1 downto 0);  -- 'n' words away from "full"
    i_empty_limit   : in unsigned(G_LOG2_DEPTH - 1 downto 0);  -- 'n' words away from "empty"

    i_debug_dump    : in std_logic
    );
end fifo_sync;

architecture fifo_sync_rtl of fifo_sync is

  -- FIFO RAM 
  type t_ram is array (natural range <>) of std_logic_vector(G_DATA_WIDTH - 1 downto 0);

  signal ram                  : t_ram(0 to 2 ** G_LOG2_DEPTH - 1) := (others => (others => '0') ) ;

  -- Xilinx-specific RAM attribute
  attribute ram_style         : string;
  attribute ram_style of ram  : signal is G_RAM_STYLE;

  signal read_pointer         : unsigned(G_LOG2_DEPTH - 1 downto 0);
  signal write_pointer        : unsigned(G_LOG2_DEPTH - 1 downto 0);
  
  signal fifo_current_fill    : unsigned(G_LOG2_DEPTH downto 0);
  signal fifo_empty_limit     : unsigned(G_LOG2_DEPTH downto 0);
  signal fifo_full_limit      : unsigned(G_LOG2_DEPTH downto 0);

  signal is_empty             : std_logic := '1';
  signal is_full              : std_logic := '0';
begin
  -- constant C_MAX_FILL : unsigned(G_LOG2_DEPTH downto 0) := to_unsigned(2 ** G_LOG2_DEPTH, fifo_current_fill'length)

  fifo_fill_control : process (clk)
  begin
    if rising_edge(clk) then
      -- fifo fill only changes when rd and wr enables are different
      if rst = '1' then
        fifo_current_fill <= (others => '0');
      elsif i_rd_en = '1' and i_wr_en = '0' and is_empty = '0' then
        fifo_current_fill <= fifo_current_fill - 1;
      elsif i_rd_en = '0' and i_wr_en = '1' and is_full = '0' then
        fifo_current_fill <= fifo_current_fill + 1;
      end if;
    end if;
  end process;

  fifo_error_control : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then 
        o_wr_error <= '0';
        o_rd_error <= '0';
      elsif i_wr_en = '1' and fifo_current_fill = to_unsigned(2 ** G_LOG2_DEPTH, fifo_current_fill'length) then
        o_wr_error <= '1';
      elsif i_rd_en = '1' and fifo_current_fill = to_unsigned(0, fifo_current_fill'length) then
        o_rd_error <= '1';
      end if;
    end if;
  end process;

    -- same thing but wanted uniform naming :) (and same size bus)
  fifo_empty_limit <= '0' & i_empty_limit;
  fifo_full_limit <= to_unsigned(2 ** G_LOG2_DEPTH, fifo_full_limit'length) - ('0' & i_full_limit);

  fifo_emptyfull_control : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then 
        is_full <= '0';
        is_empty <= '1';
      elsif i_wr_en = '1' and i_rd_en = '0' then
        if fifo_current_fill = to_unsigned(2 ** G_LOG2_DEPTH - 1, fifo_current_fill'length) then
          is_full <= '1';
        elsif fifo_current_fill = to_unsigned(0, fifo_current_fill'length) then
          is_empty <= '0';
        end if;
      elsif i_rd_en = '1' and i_wr_en = '0' then
        if fifo_current_fill = to_unsigned(1, fifo_current_fill'length) then
          is_empty <= '1';
        elsif fifo_current_fill = to_unsigned(2 ** G_LOG2_DEPTH, fifo_current_fill'length) then
          is_full <= '0';
        end if;
      end if;
    end if;
  end process;

  o_full <= is_full;
  o_empty <= is_empty;

  fifo_almost_emptyfull_control : process (fifo_current_fill, fifo_empty_limit, fifo_full_limit)
  begin
    if fifo_current_fill <= fifo_empty_limit then
      o_almost_empty <= '1';
    else
      o_almost_empty <= '0';
    end if;

    if fifo_current_fill >= fifo_full_limit then
      o_almost_full <= '1';
    else
      o_almost_full <= '0';
    end if;
  end process;

  write_ptr_controller : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        write_pointer <= (others => '0');
      -- if write is enabled we write the value and then increment pointer
      elsif i_wr_en = '1' then
        ram(to_integer(write_pointer)) <= i_data;
        write_pointer <= write_pointer + 1;
      end if;
    end if;
  end process;

  read_ptr_controller : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        read_pointer <= (others => '0');
      -- if read enabled and fifo is not empty, increment pointre, as value was already on output
      elsif i_rd_en = '1' then
        -- wrap pointer around back to 0 or incr
        read_pointer <= read_pointer + 1;
      end if;
    end if;
  end process;

  -- write out whatever data the read pointer points to
  o_data <= ram(to_integer(read_pointer));

  -- pragma translate_off
  debug_controller : process (clk)
    variable fifo_max_fill_lvl : unsigned(G_LOG2_DEPTH downto 0);
  begin
    if rising_edge(clk) then
      fifo_max_fill_lvl := max(fifo_max_fill_lvl, fifo_current_fill);

      if i_debug_dump = '1' then
        report "FIFO maximum fill: " & integer'image(to_integer(fifo_max_fill_lvl)) &
         " of maximum " & integer'image(2**G_LOG2_DEPTH) severity note;
      end if;
    end if;
  end process;
  -- pragma translate_on

end fifo_sync_rtl;
