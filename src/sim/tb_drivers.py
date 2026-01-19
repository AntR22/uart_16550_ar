import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly, ReadWrite
from cocotb.types import LogicArray, Logic
from numpy import random
from math import floor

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

class uart_host_driver:
  def __init__(self, dut, log):
    self.dut = dut
    self.log = log
    # reg copies
    self.registers = {
      "IER": LogicArray.from_unsigned(0, 8),
      "FCR": LogicArray.from_unsigned(0, 8),
      "LCR": LogicArray.from_unsigned(0, 8),
      "MCR": LogicArray.from_unsigned(0, 8),
      "LSR": LogicArray.from_unsigned(0, 8),
      "MSR": LogicArray.from_unsigned(0, 8),
      "SCR": LogicArray.from_unsigned(0, 8),
    }

  async def write_to_internal_reg(self, reg_name, value: LogicArray):
    reg_addr = get_addr(reg_name)
    self.log.debug(f"Writing {value} to {reg_name} at addr {reg_addr}")
    if reg_addr == None:
      raise RuntimeError("Reg addr was incorrect")

    if reg_name in self.registers:
      self.registers[reg_name] = value

    self.dut.i_addr.value = reg_addr
    self.dut.i_d_in.value = value
    self.dut.i_wr.value = 1
    await RisingEdge(self.dut.clk)

    if reg_name == "FCR":
      self.registers[reg_name][2:1] = LogicArray('00')
      self.registers[reg_name][5:4] = LogicArray('00')

    self.dut.i_wr.value = 0

  async def read_from_internal_reg(self, reg_name):
    reg_addr = get_addr(reg_name)
    self.log.debug(f"Reading from {reg_name} at addr {reg_addr}")
    if reg_addr == None:
      raise RuntimeError("Reg addr was incorrect")
      
    self.dut.i_addr.value = reg_addr
    self.dut.i_rd.value = 1
    await RisingEdge(self.dut.clk)
    self.dut.i_rd.value = 0
    await RisingEdge(self.dut.clk)
  
    rd_value = self.dut.o_d_out.value
    self.log.debug(f"Read {rd_value}")
    return rd_value

  async def set_baud_divisor_latch(self, baud_divisor: LogicArray):
    # make sure divisor latch bit is set to one
    LCR = self.registers["LCR"]
    await self.write_to_internal_reg("LCR", LCR | LogicArray("10000000"))
    await self.write_to_internal_reg("LS", baud_divisor[7:0])
    await self.write_to_internal_reg("MS", baud_divisor[15:8])
    # set divisor latch bit back to zero
    await self.write_to_internal_reg("LCR", LCR & LogicArray("01111111"))

  async def read_rbr(self, pop=False):
    rd_val = await self.read_from_internal_reg("RBR")
    self.log.debug(f"Read value {rd_val}")
    FCR = self.registers["FCR"]

    if pop == True:
      await self.write_to_internal_reg("FCR", FCR | LogicArray("00010000"))
      # wait an extra clk edge for next value to come to the top
      await RisingEdge(self.dut.clk)

    self.registers["FCR"] = FCR

    return rd_val

  async def write_MSR_intr_clr(self):
    MSR = self.registers["MSR"]

    await self.write_to_internal_reg("MSR", "11111111")
    #override internal reg changes
    self.registers["MSR"] = MSR

  async def write_LSR_intr_clr(self):
    LSR = self.registers["LSR"]

    await self.write_to_internal_reg("LSR", "11111111")

    self.registers["LSR"] = LSR

  async def write_FCR_intr_clr(self):
    FCR = self.registers["FCR"]

    await self.write_to_internal_reg("FCR", FCR | LogicArray("00100000"))

    self.registers["FCR"] = FCR

class uart_modem_driver:
  def __init__(self, dut, log, modem_clk, clocks_per_baud, data_size, stop_bit, parity_en, parity_even, parity_stick):
    self.dut = dut
    self.log = log
    self.modem_clk = modem_clk
    self.clocks_per_baud = clocks_per_baud - 1
    self.data_size = data_size
    self.stop_bit = stop_bit
    self.parity_en = parity_en
    self.parity_even = parity_even
    self.parity_stick = parity_stick
    log.debug("Modem write read driver Init")

  def alter_transfer_protocol(self, data_size = None, stop_bit = None, parity_en = None, parity_even = None, parity_stick = None):
    if data_size is not None:
      self.data_size = data_size

    if stop_bit is not None:
      self.stop_bit = stop_bit

    if parity_en is not None:
      self.parity_en = parity_en
    
    if parity_even is not None:
      self.parity_even = parity_even
    
    if parity_stick is not None:
      self.parity_stick - parity_stick

  async def write_value_async(self):
    pass

  async def write_parity_error(self):
    max_value = 2 ** self.data_size - 1
    value = LogicArray.from_unsigned(random.randint(0, max_value), self.data_size)
  
    self.log.debug(f"Writing out value = {value}")

    total_bits = 1 + self.data_size + self.parity_en + self.stop_bit + 1
    self.log.debug(f"ds = {self.data_size}, pe = {self.parity_en}, sb = {self.stop_bit}")
    ones_count = value.count(Logic('1'))
    parity_bit = None
    if self.parity_even == 1:
      if self.parity_stick == 1:
        parity_bit = 0        
      else:
        parity_bit = 1 if ones_count % 2 else 0
    else:
      if self.parity_stick == 1:
        parity_bit = 1
      else:
        parity_bit = 0 if ones_count % 2 else 1

    stop_bit_list = [Logic('1')] * (self.stop_bit + 1)
    
    if self.parity_en == 0:
      self.log.warning("Parity enable is zero when writing out a parity error")

    write_out = [Logic('0'), *reversed(value), ~Logic(parity_bit), *stop_bit_list]

    self.log.debug(f"Writing out {write_out} with total bits {total_bits}")
    bits_per_baud = self.clocks_per_baud # calculate number of bits needed to be 1 buad
    bits_written = 0
    bit_baud_count = 1
    while (bits_written < len(write_out)):
      await RisingEdge(self.modem_clk)
      self.dut.i_s_in_async.value = write_out[bits_written]
      if bit_baud_count == bits_per_baud:
        bit_baud_count = 1
        bits_written += 1
      else:
        bit_baud_count += 1

    self.dut.i_s_in_async.value = 1
    return value  

  async def write_frame_error(self):
    max_value = 2 ** self.data_size - 1
    value = LogicArray.from_unsigned(random.randint(0, max_value), self.data_size)
  
    self.log.debug(f"Writing out value = {value}")

    total_bits = 1 + self.data_size + self.parity_en + self.stop_bit + 1
    self.log.debug(f"ds = {self.data_size}, pe = {self.parity_en}, sb = {self.stop_bit}")
    ones_count = value.count(Logic('1'))
    parity_bit = None
    if self.parity_even == 1:
      if self.parity_stick == 1:
        parity_bit = 0        
      else:
        parity_bit = 1 if ones_count % 2 else 0
    else:
      if self.parity_stick == 1:
        parity_bit = 1
      else:
        parity_bit = 0 if ones_count % 2 else 1

    stop_bit_list = [Logic('1')] * (self.stop_bit)
    if self.parity_en == 1:
      write_out = [Logic('0'), *reversed(value), Logic(parity_bit), Logic(0), *stop_bit_list]
    else:
      write_out = [Logic('0'), *reversed(value), Logic(0), *stop_bit_list]

    self.log.debug(f"Writing out {write_out} with total bits {total_bits}")
    bits_per_baud = self.clocks_per_baud # calculate number of bits needed to be 1 buad
    bits_written = 0
    bit_baud_count = 1
    while (bits_written < len(write_out)):
      await RisingEdge(self.modem_clk)
      self.dut.i_s_in_async.value = write_out[bits_written]
      if bit_baud_count == bits_per_baud:
        bit_baud_count = 1
        bits_written += 1
      else:
        bit_baud_count += 1

    self.dut.i_s_in_async.value = 1
    return value

  async def write_incorrect_value(self, parity_error=False, frame_error=False):
    if parity_error == True:
      return await self.write_parity_error()
    
    elif frame_error == True:
      return await self.write_frame_error()
  
  async def write_correct_value(self, break_frame=False):
    # generate data to write
    if break_frame:
      max_value = 2 ** self.data_size - 1
      value = LogicArray([Logic(0)] * self.data_size)
    else:
      max_value = 2 ** self.data_size - 1
      value = LogicArray.from_unsigned(random.randint(0, max_value), self.data_size)
    
    self.log.debug(f"Writing out value = {value}")

    total_bits = 1 + self.data_size + self.parity_en + self.stop_bit + 1
    self.log.debug(f"ds = {self.data_size}, pe = {self.parity_en}, sb = {self.stop_bit}")
    ones_count = value.count(Logic('1'))
    parity_bit = None
    if self.parity_even == 1:
      if self.parity_stick == 1:
        parity_bit = 0        
      else:
         parity_bit = 1 if ones_count % 2 else 0
    else:
      if self.parity_stick == 1:
        parity_bit = 1
      else:
        parity_bit = 0 if ones_count % 2 else 1

    stop_bit_list = [Logic('1')] * (self.stop_bit + 1)
    if self.parity_en == 1 and not break_frame:
      write_out = [Logic('0'), *reversed(value), Logic(parity_bit), *stop_bit_list]
    else:
      write_out = [Logic('0'), *reversed(value), *stop_bit_list]

    self.log.debug(f"Writing out {write_out} with total bits {total_bits}")
    bits_per_baud = self.clocks_per_baud # calculate number of bits needed to be 1 buad
    bits_written = 0
    bit_baud_count = 1
    while (bits_written < len(write_out)):
      await RisingEdge(self.modem_clk)
      self.dut.i_s_in_async.value = write_out[bits_written]
      if bit_baud_count == bits_per_baud:
        bit_baud_count = 1
        bits_written += 1
      else:
        bit_baud_count += 1

    self.dut.i_s_in_async.value = 1
    return value
  
  async def write_value_chains(self, list_of_values):
    for value in list_of_values:
      self.dut.i_s_in_async.value = value
      await RisingEdge(self.modem_clk)

  async def write_false_start_bit(self, clocks_low):
    if clocks_low >= floor(self.clocks_per_baud / 2):
      self.log.warning("This start bit will be interpreted as a valid start")

    bits_per_baud = self.clocks_per_baud
    bits_written = 0
    self.dut.i_s_in_async.value = 0
    while(bits_written < clocks_low):
      await RisingEdge(self.modem_clk)
      bits_written += 1

    self.dut.i_s_in_async.value = 1
    while(bits_written <= bits_per_baud):
      await RisingEdge(self.modem_clk)
      bits_written += 1

  async def write_num_value(self, num_values, write_type):
    if num_values > 2 ** self.dut.G_FIFO_LOG2_DEPTH.value:
      self.log.warning("Writing more values than the receiver fifo can hold. This may cause some values to be dropped if host does not read.")

    values_written = []
    for x in range(num_values):
      if write_type == "correct":
        values_written.append(await self.write_correct_value())
      else:
        values_written.append(await self.write_correct_value())

    return values_written

  # TODO make this asynchronous somehow for testing
  def change_modem_input_values(self, dut, cts_val: Logic = None, dcd_val: Logic = None,
                                      dsr_val: Logic = None, ri_val: Logic = None):
    if cts_val is not None:
      dut.i_cts_async.value = cts_val
      self.log.debug("Changed cts val")

    if dcd_val is not None:
      dut.i_dcd_async.value = dcd_val

    if dsr_val is not None:
      dut.i_dsr_async.value = dsr_val

    if ri_val is not None:
      dut.i_ri_async.value = ri_val
      self.log.debug(f"Changed ri val = {ri_val}")


  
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
    clks_per_baud = self.clocks_per_baud
    bits_per_data_frame = 1 + self.data_size + self.parity_en
    stop_bit = self.stop_bit
    self.log.debug(f"bits per data frame = {bits_per_data_frame - 1}")
    previous_value = 1
    sampled_mid_bit_value = None

    while (values_read < num_values_to_read):      
      await RisingEdge(self.modem_clk)
      await ReadOnly()
      # self.log.debug(f"values_read : {values_read}")
      cur_value = self.dut.o_s_out.value  
      #self.log.debug(f"Values this cc=\nstate: {state}\ncur_value: {cur_value}\nclk_in_bit_count: {clk_in_bit_count}")
      # if len(bits_read_in) > 0:
      #   self.log.debug(f" last value sampled {bits_read_in[len(bits_read_in) - 1]}")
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
            if self.data_size == 5 and stop_bit == 1:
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
          self.log.debug("Stop bit state")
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


