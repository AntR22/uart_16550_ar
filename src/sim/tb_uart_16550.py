import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly, ReadWrite
from cocotb.types import LogicArray, Logic
from numpy import random
from math import floor
from tb_drivers import uart_host_driver, uart_modem_driver

addr_lookup = {
  "RBR": LogicArray.from_unsigned(0, 3),
  "THR": LogicArray.from_unsigned(0, 3),
  "IER": LogicArray.from_unsigned(1, 3),
  "IIR": LogicArray.from_unsigned(2, 3),
  "FCR": LogicArray.from_unsigned(2, 3),
  "LCR": LogicArray.from_unsigned(3, 3),
  "MCR": LogicArray.from_unsigned(4, 3),
  "LSR": LogicArray.from_unsigned(5, 3),
  "MSR": LogicArray.from_unsigned(6, 3),
  "SCR": LogicArray.from_unsigned(7, 3),
  "LS" : LogicArray.from_unsigned(0, 3),
  "MS" : LogicArray.from_unsigned(1, 3),
}

def get_name_from_addr(addr: LogicArray):
  for key, value in addr_lookup:
    if value == addr:
      return key
  raise RuntimeError("Searched addr table and could not find addr")

def get_addr(reg_name):
  return addr_lookup.get(reg_name, None)

class tb_uart_16550:
  def __init__(self, dut, log):
    self.dut = dut
    self.log = log
    self.dut.rst.value = 0
    self.dut.clk.value = 0
    self.modem_clk = Logic(0)
    self.modem_task = None
    self.baud_clk = Logic(0)
    self.baud_task = None
    self.dut.i_18MHz_strobe.value = 0
    self.strobe_task = None
    self.dut.i_d_in.value = LogicArray.from_unsigned(0, 8)
    self.dut.i_addr.value = LogicArray.from_unsigned(0, 3)
    self.dut.i_rd.value = 0
    self.dut.i_wr.value = 0
    self.dut.i_s_in_async.value = 1
    self.dut.i_cts_async.value = 1
    self.dut.i_dcd_async.value = 1
    self.dut.i_dsr_async.value = 1
    self.dut.i_ri_async.value = 1

  def start_clock(self, period):
    self.log.debug("Starting clock")
    clock = Clock(self.dut.clk, period, unit="ns")
    clock.start(start_high=False)
    self.log.debug("Finishing clock")

  async def reset(self, clk_count=2):
    self.log.debug("Resetting")
    self.dut.rst.value = 1
    for x in range(clk_count):
      await RisingEdge(self.dut.clk)
    self.dut.rst.value = 0

  def start_strobe_in(self):
    if self.strobe_task is not None:
      raise RuntimeError("Already generating a baud clk")
    
    self.strobe_task = cocotb.start_soon(self._baud_strobe_start())
    self.log.debug("Started baud clock")

  def stop_strobe_in(self):
    if self.strobe_task is None:
      raise RuntimeError("No baud being generated")

    self.strobe_task.cancel()
    self.strobe_task = None
    self.log.debug("Stopped baud clock")

  async def _baud_strobe_start(self):
    cc_array = [16, 16, 16, 17, 16, 16, 17, 16, 16, 16, 17, 16, 16, 16, 17, 16, 16, 17, 16, 16, 16, 17, 16, 16, 17]
    cc_array_i = 0

    self.dut.i_18MHz_strobe.value = 0
    counter = 0
    strb_on = False
    while True:
      await RisingEdge(self.dut.clk)
      if cc_array_i == (len(cc_array)):
        cc_array_i = 0

      if strb_on:
        self.dut.i_18MHz_strobe.value = 0
        strb_on = False

      if counter == cc_array[cc_array_i] + 1:
        counter = 0
        cc_array_i += 1
        self.dut.i_18MHz_strobe.value = 1
        strb_on = True
      else:
        counter += 1

  def start_modem_clock(self, num_strobes):
    if self.modem_task is not None:
      raise RuntimeError("Already generating a baud clk")
    
    self.modem_task = cocotb.start_soon(self._run_modem_clock(num_strobes))
    self.log.debug("Started baud clock")

  def stop_modem_clock(self):
    if self.modem_task is None:
      raise RuntimeError("No baud being generated")

    self.modem_task.cancel()
    self.modem_task = None
    self.log.debug("Stopped baud clock")

  async def _run_modem_clock(self, num_strobes):
    """
      uses 18.432 MHz strobe to generate 16 * baud
    """
    count = 0
    self.modem_clk = Logic(0)
    while True:
      await RisingEdge(self.dut.i_18MHz_strobe)

      if count == num_strobes:
        self.modem_clk = Logic(1)
        count = 0
      else:
        self.modem_clk = Logic(0)
        count += 1

  def start_baudrate_clock(self, num_strobes):
    if self.baud_task is not None:
      raise RuntimeError("Already generating a baud clk")
    
    self.baud_task = cocotb.start_soon(self._run_baud_rate_clock(num_strobes))
    self.log.debug("Started baud clock")

  def stop_baudrate_clock(self):
    if self.baud_task is None:
      raise RuntimeError("No baud being generated")

    self.baud_task.cancel()
    self.baud_task = None
    self.log.debug("Stopped baud clock")

  async def _run_baud_rate_clock(self, num_strobes):
    count = 0
    self.baud_clk = Logic(0)
    while True:
      await RisingEdge(self.dut.i_18MHz_strobe)

      if count == num_strobes:
        self.baud_clk = Logic(1)
        count = 0
      else:
        self.baud_clk = Logic(0)
        count += 1

  async def wait(self, num_clocks):
    for x in range(num_clocks):
      await RisingEdge(self.dut.clk)

  def is_tx_frame_correct_format(self, logic_array: LogicArray, data_size, parity_en, stop_bit, parity_even, parity_stick):
    '''
      Checks whether frame is correctly formatted. Pass in full frame.
    '''
    
    #frame_size = data_size + parity_en + stop_bit + 2

    ones_count = 0
    for num, x in enumerate(reversed(logic_array)):
      if num == 0:
        self.log.debug("Num 0")
        assert(int(x) == 0)

      elif num > 0 and num <= data_size:
        if x == Logic('1'):
          ones_count += 1

        self.log.debug(f"Data {num}")

      elif num == 1 + data_size and parity_en == 1:
        self.log.debug(f"parity {ones_count} {(1 if (ones_count % 2 == 1) else 0)}")

        if parity_even == 1:
          if parity_stick == 1:
            assert(int(x) == 0)
          else:
            assert(int(x) == (1 if (ones_count % 2 == 1) else 0))
        else:
          if parity_stick == 1:
            assert(int(x) == 1)
          else:
            assert(int(x) == (0 if (ones_count % 2 == 1) else 1))

      elif num > 1 + data_size:
        # stop bits
        assert(int(x) == 1)

  async def test_tx(self, host, modem, LCR, data_size, stop_bit, parity_en, parity_even, parity_stick):
    await host.write_to_internal_reg("LCR", LCR)
    max_value = 2 ** data_size - 1

    modem.alter_transfer_protocol(data_size, stop_bit, parity_en, parity_even, parity_stick)
    value = LogicArray.from_unsigned(random.randint(0, max_value), data_size)

    padd = LogicArray([Logic(0) for i in range(8 - data_size)])

    value_padd =LogicArray([*padd, *value])
    self.log.debug(f"value padd = {value_padd}")

    self.log.debug(f"Writing value = {value_padd} sb = {stop_bit}")
    await host.write_to_internal_reg("THR", value_padd)
    value_read = LogicArray(reversed((await modem.read_values(1))[0]))
    self.is_tx_frame_correct_format(value_read, data_size, parity_en, stop_bit, parity_even, parity_stick)
    self.log.debug(f"value read {value_read}")
    value_read = value_read[data_size:1]
    self.log.debug(f"value read {value_read}")
    assert(value_read == value)
    
    await self.wait(10)

  
  def is_frame_data_correct(self, logic_array_tx: LogicArray, logic_array_rx: LogicArray, data_size):
    '''
    Compares correct number of bits in the array according to char length
      logic_array_tx should be the data before input to uart, essentially the char data (before any transmitter format).
      logic_array_rx should be the data retreived from uart (after format) 
    '''
    logic_array_rx = LogicArray(reversed(logic_array_rx))
    self.log.debug(f"{LogicArray(logic_array_tx[data_size - 1:])} - {logic_array_rx[data_size:1]}") 
    assert(logic_array_rx[data_size:1] == LogicArray(logic_array_tx[data_size - 1:]))

  def is_tx_data_correct(self, write_vals, read_vals, data_size):
    assert(len(write_vals) == len(read_vals))

    for x in range(len(write_vals)):
      self.log.debug(f"{write_vals[x]} - {read_vals[x]}")
      self.is_frame_data_correct(write_vals[x], read_vals[x], data_size)
      

  async def test_brk_bit_rx(self, host, modem, LCR, data_size, stop_bit, parity_en, pop=True):
    await host.write_to_internal_reg("LCR", LCR)
    modem.alter_transfer_protocol(data_size=data_size, stop_bit=stop_bit, parity_en=parity_en, parity_even=0, parity_stick=0)
    wr_value = await modem.write_correct_value(break_frame=True)
    await self.wait(500)
    assert(self.dut.o_intr.value == Logic(1))
    # assert break interrupt is there
    lsr = await host.read_from_internal_reg("LSR")
    assert(lsr[4] == Logic(1))
    self.log.debug(f"lsr = {lsr}, bit 4 should be high and intr = 1")

    rd_value = await host.read_rbr(pop=True)

    assert(wr_value == rd_value[(data_size - 1):0])

  async def test_brk_bit_tx(self, host, modem, LCR, d_size, stop_bit, parity_en):
    await host.write_to_internal_reg("LCR", LCR)
    modem.alter_transfer_protocol(data_size=d_size, stop_bit=stop_bit, parity_en=parity_en, parity_even=0, parity_stick=0)
    # write random (will be overwritten by break bit anyway)
    await host.write_to_internal_reg("THR", LogicArray("11111111"))
    value_read = LogicArray(reversed((await modem.read_values(1))[0]))
    await self.wait(1)
    self.log.debug(f"value = {value_read[(d_size-1):0]}")

    assert(value_read[(d_size-1):0] == LogicArray("00000000")[(d_size-1):0])

  async def test_rx(self, host, modem, LCR, data_size, stop_bit, parity_en, parity_even, parity_stick, pop=True):
    await host.write_to_internal_reg("LCR", LCR)
    await self.wait(50)
    modem.alter_transfer_protocol(data_size, stop_bit, parity_en, parity_even, parity_stick)
    wr_value = await modem.write_correct_value()
    await self.wait(100)
    if pop:
      rd_value = await host.read_rbr(pop=pop)
      self.log.debug(f"{rd_value[(data_size - 1):0]} == {wr_value}")
      assert(wr_value == rd_value[(data_size - 1):0])

  def generate_lcr(self, data_size, stop_bit= 0, parity_en = 0, parity_even = 0, parity_stick = 0, break_en = 0, dlab_en = 0):
    if data_size > 8 or data_size < 5:
      raise RuntimeError(f"generate_lcr: data size out of bounds : {data_size}")

    word_len_int = data_size - 5
    word_len = LogicArray.from_unsigned(word_len_int, 2)

    return LogicArray([dlab_en, break_en, parity_stick, parity_even, parity_en, stop_bit, *word_len], 8)
  
  async def multi_rx(self, host, modem, num_reads):
    successful_reads = min(num_reads, 16)
    write_list = []
    for x in range(0, num_reads):
      wr_value = await modem.write_correct_value()
      write_list.append(wr_value)

    for x in range(0, successful_reads):
      rd_value = await host.read_rbr(pop=True)
      self.log.debug(f"rx = {rd_value} rr = {write_list[x]}")
      assert(write_list[x] == rd_value[(modem.data_size - 1):0])

  async def multi_tx(self, host, modem, num_writes):
    successful_writes = min(num_writes, 16)
    read_task = cocotb.start_soon(modem.read_values(successful_writes))
    write_vals = []
    for x in range(1, num_writes):
      value = LogicArray.from_unsigned(x, 8)
      self.log.debug(f"value = {value}")
      await host.write_to_internal_reg("THR", value)
      write_vals.append(value)

    read_vals = await read_task

    if num_writes > successful_writes:
      write_vals = write_vals[0:successful_writes]

    self.is_tx_data_correct(write_vals, read_vals, data_size=7)

  async def setup(self, baud_divisor_value, baud_multiplier):
    """
      baud divisor value is used by both dut and test drivers
      baud multiplier is only there for the test drivers
    """
    divisor_array = LogicArray.from_unsigned(baud_divisor_value, 16)

    # perfect number of clocks, not sure why it had to be 14.3 (shouldve been 15)
    clk_per_baud = floor(baud_multiplier * baud_divisor_value)
    clock_period = 3.332 # ns

    host = uart_host_driver(self.dut, self.log)
    modem = uart_modem_driver(self.dut, self.log, self.dut.i_18MHz_strobe, clocks_per_baud=clk_per_baud, data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0)

    self.start_clock(clock_period)
    self.start_strobe_in()

    # starts modem at 
    self.start_modem_clock(baud_divisor_value)

    await self.reset()

    await host.set_baud_divisor_latch(divisor_array)

    # need to wait for first baud clock (or else cant edge detect)
    await self.wait(100)
    return host, modem