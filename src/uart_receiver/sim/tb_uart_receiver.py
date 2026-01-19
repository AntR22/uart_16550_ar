import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly, ReadWrite
from cocotb.types import LogicArray, Logic
from numpy import random
from pprint import pprint

class tb_rx:
  def __init__(self, dut, log, init_lcr, init_fcr):
    self.dut = dut
    self.log = log
    self.dut.rst.value = 0
    self.dut.clk.value = 0
    self.dut.i_s_in_async.value = 1
    self.dut.i_16_baud.value = 0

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

  def start_baud_16_in(self, num_clk_per_8_baud):
    if self.baud_task is not None:
      raise RuntimeError("Already generating a baud clk")
    
    self.baud_task = cocotb.start_soon(self.baud_strobe_start(num_clk_per_8_baud))
    self.log.debug("Started baud clock")

  def stop_baud_16_in(self):
    if self.baud_task is None:
      raise RuntimeError("No baud being generated")

    self.baud_task.cancel()
    self.baud_task = None
    self.log.debug("Stopped baud clock")

  async def baud_strobe_start(self, num_clk_per_8_baud):
    self.dut.i_16_baud.value = 0
    counter = 0
    strb_on = False
    while True:
      await RisingEdge(self.dut.clk)
      counter += 1
      if strb_on:
        self.dut.i_16_baud.value = 0
        strb_on = False
      elif counter == num_clk_per_8_baud:
        strb_on = True
        counter = 0
        self.dut.i_16_baud.value = 1
  
  def is_frame_data_correct(self, logic_array1: LogicArray, logic_array_2: LogicArray):
    '''
    Compares correct number of bits in the array according to char length
    '''
    data_size = int(self.dut.i_line_control_reg.value[1:0]) + 4
    self.log.debug(f"logicarray1:\n{logic_array1}\nlogicarray2:\n{logic_array_2}")
    assert(logic_array1[data_size:] == logic_array_2[data_size:])

  def is_list_frame_data_correct(self, write_results, read_results):
    assert(len(write_results) == len(read_results))
    self.log.debug(f"Checking number of reads ({len(write_results)}) equal number of writes ({len(read_results)})")

    for x in range(len(write_results)):
      self.log.debug(f"Checking data number {x}")
      self.is_frame_data_correct(write_results[x], read_results[x]['value'])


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

class rx_write_and_read_driver:
  def __init__(self, dut, log):
    self.dut = dut
    self.log = log
    log.debug("TX write read driver Init")

  async def write_value_async(self):
    pass

  async def write_incorrect_value(self, parity_error=False, stop_bit_error=False, start_bit_error=False):
    pass

  async def write_correct_value(self):
    # generate data to write
    max_value = 2 ** (int(self.dut.i_line_control_reg.value[1:0]) + 5) - 1
    value = LogicArray.from_unsigned(random.randint(0, max_value), int(self.dut.i_line_control_reg.value[1:0]) + 5)
    self.log.debug(f"Writing out value = {value}")
    
    data_size = int(self.dut.i_line_control_reg.value[1:0]) + 5
    stop_bit = random.randint(1, 5) # random stop bit because recceiver shouldnt care
    parity_en = int(self.dut.i_line_control_reg.value[3])
    parity_even = int(self.dut.i_line_control_reg.value[4])
    parity_stick = int(self.dut.i_line_control_reg.value[5])

    total_bits = 1 + data_size + parity_en + stop_bit

    ones_count = value.count(Logic('1'))
    parity_bit = None
    if parity_even == 1:
      if parity_stick == 1:
        parity_bit = 0        
      else:
         parity_bit = 1 if ones_count % 2 else 0
    else:
      if parity_stick == 1:
        parity_bit = 1
      else:
        parity_bit = 0 if ones_count % 2 else 1

    stop_bit_list = [Logic('1')] * stop_bit
    if parity_en == 1:
      write_out = [Logic('0'), *reversed(value), Logic(parity_bit), *stop_bit_list]
    else:
      write_out = [Logic('0'), *reversed(value), *stop_bit_list]

    self.log.debug(f"Writing out {write_out} with total bits {total_bits}")
    bits_per_baud = 15
    bits_written = 0
    bit_baud_count = 0
    while (bits_written < total_bits):
      await RisingEdge(self.dut.i_16_baud)
      self.dut.i_s_in_async.value = write_out[bits_written]
      if bit_baud_count == bits_per_baud:
        bit_baud_count = 0
        bits_written += 1
      else:
        bit_baud_count += 1

    self.dut.i_s_in_async.value = 1
    return value

  async def write_num_value(self, num_values, write_type):
    if num_values > 2 ** self.dut.G_FIFO_LOG2_DEPTH.value:
      self.log.warning("Writing more values than the receiver fifo can hold. This may cause some values to be dropped.")

    values_written = []
    for x in range(num_values):
      if write_type == "correct":
        values_written.append(await self.write_correct_value())
      else:
        values_written.append(await self.write_correct_value())

    return values_written

  async def read_values(self, num_values_to_read):
    '''
    This will act as a host until it receives num_values_to_read 
    '''
    list_of_values = []
    pop = False
    latency_count = 0

    while len(list_of_values) < num_values_to_read:
      await RisingEdge(self.dut.clk)

      if latency_count > 0:
        latency_count -= 1

      if pop:
        self.dut.i_fifo_control_reg.value = '00010001'
        pop = False
      else:
        self.dut.i_fifo_control_reg.value = '00000001'

      await ReadOnly()

      if self.dut.o_rx_ready.value == 0 and latency_count == 0:
        value = self.dut.o_received_buffer.value
        # pop the value
        pop = True
        lsr = self.dut.o_line_status_reg.value
        latency_count = 15
        data = {"value": value, "lsr": lsr}
        self.log.debug(f"Reading value from rx: {data}")

        list_of_values.append(data)

    return list_of_values