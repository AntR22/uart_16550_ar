import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly, ReadWrite
from cocotb.types import LogicArray, Logic
from numpy import random
from pprint import pprint

class tb_tx:
  def __init__(self, dut, log, init_lcr, init_fcr):
    self.dut = dut
    self.log = log
    self.dut.rst.value = 0
    self.dut.clk.value = 0
    self.dut.i_new_char_tx.value = 0
    self.dut.i_transmit_hold_reg.value = LogicArray.from_unsigned(0, self.dut.G_REG_BUS_WIDTH.value)
    self.baud_task = None
    self.log.debug("Init TB")

    self.dut.i_line_control_reg.value = LogicArray(init_lcr)
    self.dut.i_fifo_control_reg.value = LogicArray(init_fcr)

  async def start_clock(self):
    self.log.debug("Starting clock")
    clock = Clock(self.dut.clk, 4, unit="ns")
    clock.start(start_high=False)
    self.log.debug("Finishing clock")

  async def reset(self):
    self.log.debug("Resetting")
    self.dut.rst.value = 1
    await RisingEdge(self.dut.clk)
    await RisingEdge(self.dut.clk)
    self.dut.rst.value = 0

  def change_lcr(self, string_value):
    self.dut.i_line_control_reg.value = LogicArray(string_value)

  def change_fcr(self, string_value):
    self.dut.i_fifo_control_reg.value = LogicArray(string_value)

  def start_baud_8_in(self, num_clk_per_8_baud):
    if self.baud_task is not None:
      raise RuntimeError("Already generating a baud clk")
    
    self.baud_task = cocotb.start_soon(self.baud_strobe_start(num_clk_per_8_baud))
    self.log.debug("Started baud clock")

  def stop_baud_8_in(self):
    if self.baud_task is None:
      raise RuntimeError("No baud being generated")

    self.baud_task.cancel()
    self.baud_task = None
    self.log.debug("Stopped baud clock")

  async def baud_strobe_start(self, num_clk_per_8_baud):
    self.dut.i_8_baud.value = 0
    counter = 0
    strb_on = False
    while True:
      await RisingEdge(self.dut.clk)
      counter += 1
      if strb_on:
        self.dut.i_8_baud.value = 0
        strb_on = False
      elif counter == num_clk_per_8_baud:
        strb_on = True
        counter = 0
        self.dut.i_8_baud.value = 1
  
  def is_tx_frame_correct_format(self, logic_array: LogicArray):
    '''
      Returns bool on whether frame is correctly formatted. Pass in start bit to the first stop bit inclusive.
    '''
    data_size = int(self.dut.i_line_control_reg.value[1:0]) + 5
    stop_bit = int(self.dut.i_line_control_reg.value[2])
    parity_en = int(self.dut.i_line_control_reg.value[3])
    parity_even = int(self.dut.i_line_control_reg.value[4])
    parity_stick = int(self.dut.i_line_control_reg.value[5])
    break_bit = int(self.dut.i_line_control_reg.value[6])
    
    frame_size = data_size + parity_en + stop_bit + 2
  
    assert(frame_size == len(logic_array))

    ones_count = 0

    if break_bit == 1:
      for num, x in enumerate(logic_array):
        if num < frame_size:
          assert(int(x) == 0)
        else:
          assert(int(x) == 1)
    else:
      # first value
      
      for num, x in enumerate(logic_array):
        if num == 0:
          self.log.debug("Num 0")
          assert(int(x) == 0)

        elif num > 0 and num <= data_size:
          if x == Logic('1'):
            ones_count += 1

          self.log.debug(f"Data {num}")

        elif num == 1 + data_size and parity_en == 1:
          self.log.debug(f"parity {ones_count}")

          if parity_even == 1:
            if parity_stick == 1:
              assert(int(x) == 0)
            else:
              assert(int(x) == 1 if ones_count % 2 else 0)
          else:
            if parity_stick == 1:
              assert(int(x) == 1)
            else:
              assert(int(x) == 0 if ones_count % 2 else 1)

        elif num > 1 + data_size:
          # stop bits
          assert(int(x) == 1)

  def is_frame_data_correct(self, logic_array_tx: LogicArray, logic_array_rx: LogicArray):
    '''
    Compares correct number of bits in the array according to char length
      logic_array_tx should be the data before input to uart, essentially the char data (before any transmitter format).
      logic_array_rx should be the data retreived from uart (after format) 
    '''
    formatted_tx_array = []
    formatted_rx_array = []

    for i in range(len(logic_array_rx)):
      formatted_rx_array.append(logic_array_rx[i])

    for i in range(len(logic_array_tx)):
      formatted_tx_array.append(logic_array_tx[i])

    formatted_rx_array = list(reversed(formatted_rx_array))

    # chop off start bit
    formatted_rx_array = formatted_rx_array[1:]
    data_size = int(self.dut.i_line_control_reg.value[1:0]) + 5

    assert(formatted_rx_array[:data_size] == formatted_tx_array[:data_size])

  def is_list_frame_data_correct(self, write_results, read_results):
    assert(len(write_results) == len(read_results))
    self.log.debug(f"Checking number of reads ({len(write_results)}) equal number of writes ({len(read_results)})")

    for x in range(len(write_results)):
      self.log.debug(f"Checking data number {x}")
      self.is_frame_data_correct(write_results[x], read_results[x])

  def is_list_tx_frame_correct_format(self, tx_results):
    
    for x in range(len(tx_results)):
      self.log.debug(f"Checking frame number {x} format")
      self.is_tx_frame_correct_format(tx_results[x])

# class tx_monitor:
#   def __init__(self, dut, log, start_checkers):
#     self.dut = dut
#     self.log = log

#     self.transmission_serialiser_contents = []
#     self.transmission_fifo_contents = []

#     self.task = None
#     self.log.debug("Init Monitor")
#     if start_checkers:
#       self.start()

#   def start(self):
#     self.log.debug("Starting Monitor")
#     if self.task is not None:
#       raise RuntimeError("Cannot start the monitor as it is running")
    
#     self.task = cocotb.start_soon(self._run_io_check())

#     self.log.debug("Finished Starting Monitor")

#   def stop(self):
#     self.log.debug("Stopping Monitor")
#     if self.task is None:
#       raise RuntimeError("Cannot stop the monitor as it was not running")
#     self.task.cancel()
#     self.task = None
#     self.log.debug("Finished Stopping Monitor")

#   async def _run_io_check(self):
#     self.log.debug("Running Monitor")

#     while (True):
#       await RisingEdge(self.dut.clk)
#       await ReadOnly()

#       # if tx fifo is full and we are trying to write the value will be dropped
#       if self.dut.i_new_char_tx == 1 and len(self.transmission_fifo_contents) < 2 ** self.G_FIFO_LOG2_DEPTH.value:
#         self.transmission_fifo_contents.append(self.dut.i_transmit_hold_reg.value)

#   async def _run_status_check(self):
#     pass

class tx_write_and_read_driver:
  def __init__(self, dut, log):
    self.dut = dut
    self.log = log
    log.debug("TX write read driver Init")

  async def write_value(self):
    # generate data to write
    max_value = 2 ** self.dut.G_REG_BUS_WIDTH.value - 1
    value = LogicArray.from_unsigned(random.randint(0, max_value), self.dut.G_REG_BUS_WIDTH.value)
    #value = LogicArray("10101101") # processed (1)10101011010
    self.log.debug(f"Writing out value = {value}")
    self.dut.i_transmit_hold_reg.value = value 
    self.dut.i_new_char_tx.value = 1
    await RisingEdge(self.dut.clk)
    self.dut.i_new_char_tx.value = 0
    return value

  async def write_num_value(self, num_values):
    if num_values > 2 ** self.dut.G_FIFO_LOG2_DEPTH.value:
      self.log.warning("Writing more values than the transmit fifo can hold. This will cause some values to be dropped.")

    values_written = []
    for x in range(num_values):
      values_written.append(await self.write_value())

    return values_written

  async def read_values(self, num_values_to_read):
    '''
      This will act as a uart receiver until it receives num_values_to_read 
    '''
    list_of_values = []
    bits_read_in = []
    values_read = 0

    IDLE_STATE = 0
    START_STATE = 1
    DATA_STATE = 2
    STOP_BIT_STATE = 3
    STOP_BIT2_STATE = 4
    STOP_BIT15STATE = 5

    state = IDLE_STATE
    clk_in_bit_count = 0
    zero_chain_count = 0
    clks_per_baud = 7
    bits_per_data_frame = int(self.dut.i_line_control_reg.value[1:0]) + 5 + int(self.dut.i_line_control_reg.value[3]) + 1
    stop_bit = int(self.dut.i_line_control_reg.value[2])
    self.log.debug(f"bits per data frame = {bits_per_data_frame} = {int(self.dut.i_line_control_reg.value[1:0])} + {int(self.dut.i_line_control_reg.value[3])}")
    previous_value = 1
    sampled_mid_bit_value = None

    while (values_read < num_values_to_read):      
      await RisingEdge(self.dut.i_8_baud)
      await ReadOnly()
      self.log.debug(f"values_read : {values_read}")
      cur_value = self.dut.o_s_out.value  
      #self.log.debug(f"Values this cc=\nstate: {state}\ncur_value: {cur_value}\nclk_in_bit_count: {clk_in_bit_count}")
      if len(bits_read_in) > 0:
        self.log.debug(f" last value sampled {bits_read_in[len(bits_read_in) - 1]}")
      # sampled middle value
      if clk_in_bit_count == (clks_per_baud // 2):
        sampled_mid_bit_value = cur_value

      if state == IDLE_STATE:
        # detected edge
        if cur_value == 0 and previous_value == 1:
          state = START_STATE
          clk_in_bit_count = 1
          zero_chain_count = 1

      elif state == START_STATE:

        if clk_in_bit_count == clks_per_baud:
          if sampled_mid_bit_value == 0:
            # start of frame
            bits_read_in.append(sampled_mid_bit_value)
            self.log.debug(f"Appending {sampled_mid_bit_value} in state: {state}")
            state = DATA_STATE

            clk_in_bit_count = 0
          else:
            if cur_value == 1:
              # return to start
              state = IDLE_STATE
            else:
              clk_in_bit_count = zero_chain_count + 1
              zero_chain_count = 1
              state = START_STATE
        else:
          if cur_value == 0:
            zero_chain_count += 1
          else:
            zero_chain_count = 0

          clk_in_bit_count += 1

      elif state == DATA_STATE:
        if clk_in_bit_count == clks_per_baud:
          # read data, add to list 
          bits_read_in.append(sampled_mid_bit_value)
          self.log.debug(f"Appending {sampled_mid_bit_value} in state: {state}")
          clk_in_bit_count = 0

          if len(bits_read_in) == bits_per_data_frame:
            if int(self.dut.i_line_control_reg.value[1:0]) == 0 and stop_bit == 1:
              state = STOP_BIT15STATE
            elif stop_bit == 1:
              state = STOP_BIT2_STATE
            else:
              state = STOP_BIT_STATE

        else:
          clk_in_bit_count += 1

      elif state == STOP_BIT_STATE:
        if clk_in_bit_count == clks_per_baud:
          bits_read_in.append(sampled_mid_bit_value)
          self.log.debug(f"Appending {sampled_mid_bit_value} in state: {state}")
          assert(sampled_mid_bit_value == 1)
          print("Bits read in:\n")
          self.log.debug("Stop bit state")
          pprint(bits_read_in)
          list_of_values.append(LogicArray(bits_read_in))
          values_read += 1
          bits_read_in.clear()
          state = IDLE_STATE
          clk_in_bit_count = 0
        else:
          clk_in_bit_count += 1

      elif state == STOP_BIT2_STATE:
        if clk_in_bit_count == clks_per_baud * 2:
          bits_read_in.append(sampled_mid_bit_value)
          bits_read_in.append(sampled_mid_bit_value)
          self.log.debug(f"Appending {sampled_mid_bit_value} in state: {state}")
          assert(sampled_mid_bit_value == 1)
          list_of_values.append(LogicArray(bits_read_in))
          values_read += 1
          bits_read_in.clear()
          state = IDLE_STATE
          clk_in_bit_count = 0
        else:
          clk_in_bit_count += 1

      elif state == STOP_BIT15STATE:
        if clk_in_bit_count == (clks_per_baud * 3) // 2:
          bits_read_in.append(sampled_mid_bit_value)
          self.log.debug(f"Appending {sampled_mid_bit_value} in state: {state}")
          assert(sampled_mid_bit_value == 1)
          list_of_values.append(LogicArray(bits_read_in))
          values_read += 1
          bits_read_in.clear()
          state = IDLE_STATE
          clk_in_bit_count = 0
        else:
          clk_in_bit_count += 1
      else:
        self.log.critical("read_values state machine broke")

      previous_value = cur_value

    return list_of_values


