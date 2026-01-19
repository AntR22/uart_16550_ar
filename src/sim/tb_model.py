import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly, ReadWrite
from cocotb.types import LogicArray, Logic
from pprint import pprint

class uart_model:
  def __init__(self, log, clk, modem_clk, bits_per_clk):
    self.log = log
    self.clk = clk
    self.modem_clk = modem_clk
    self.bits_per_clk = bits_per_clk
    self.tx_queue = []
    self.rx_queue = []
    self.registers = {
      "IER": LogicArray.from_unsigned(0, 8),
      "IIR": LogicArray.from_unsigned(0, 8),
      "FCR": LogicArray.from_unsigned(0, 8),
      "LCR": LogicArray.from_unsigned(0, 8),
      "MCR": LogicArray.from_unsigned(0, 8),
      "LSR": LogicArray.from_unsigned(0, 8),
      "MSR": LogicArray.from_unsigned(0, 8),
      "SCR": LogicArray.from_unsigned(0, 8),
      "LS" : LogicArray.from_unsigned(0, 8),
      "MS" : LogicArray.from_unsigned(0, 8),
    }
    self.fcr_clear = False
    self.tx_output = 1

  def reset(self):
    self.registers["IER"] = LogicArray.from_unsigned(0, 8)
    self.registers["IIR"] = LogicArray.from_unsigned(1, 8)
    self.registers["FCR"] = LogicArray.from_unsigned(0, 8)
    self.registers["LCR"] = LogicArray.from_unsigned(0, 8)
    self.registers["MCR"] = LogicArray.from_unsigned(0, 8)
    self.registers["LSR"] = LogicArray.from_unsigned(0, 8)
    self.registers["MSR"][3:0] = LogicArray.from_unsigned(0, 4)
    self.tx_output = 1
    self.rx_queue.clear()
    self.tx_queue.clear()

  def insert_value_to_tx(self, value):
    self.tx_queue.append(value)

  def insert_value_being_rxd(self, value):
    self.rx_queue.append((value, True))
  
  def next_expected_rx_value(self):
    if len(self.rx_queue) == 0:
      self.log.warning("Attempted to check an empty rx queue")
    else:  
      return self.rx_queue.pop(0)[0]

  def next_expected_tx_value(self):
    if len(self.tx_queue) == 0:
      self.log.warning("Attempted to check an empty rx queue")
    else:  
      return self.tx_queue.pop(0)

  def get_current_tx_out(self):
    return self.tx_output
  
  def set_current_tx_out(self, value):
    if value < 0 or value > 1:
      raise RuntimeError
    else:
      self.tx_output = value
    
  def read_register(self, reg_name):
    if reg_name == "RBR":
      return self.next_expected_rx_value()

    return self.registers[reg_name]

  def write_register(self, reg_name, value: LogicArray):
    if reg_name == "THR":
      self.insert_value_to_tx(value)
    elif reg_name == "MSR":
      self.registers["MSR"][3:0] = LogicArray("0000")
    elif reg_name == "LSR":
      if not self.check_rx_q_errors():
        self.registers["LSR"][7] = Logic(0)

      self.registers["LSR"][1] = Logic(0)

    elif reg_name == "FCR":
      self.fcr_clear = True
    else:
      self.registers[reg_name] = value

  def update_inputs(self, dut):
    self.cts_in = dut.i_cts_async.value
    self.dcd_in = dut.i_dcd_async.value
    self.dsr_in = dut.i_dsr_async.value
    self.ri_in = dut.i_ri_async.value

  async def _run_fcr_handling(self):
    FCR = self.registers["FCR"]
    clear_count = 0
    while (True):
      await RisingEdge(self.clk)
      if clear_count == 2:
        self.fcr_clear = False
        FCR[2:1] = LogicArray("00")
        FCR[5:4] = LogicArray("00")

  async def _run_lsr_handling(self):

    while (True):
      await RisingEdge(self.clk)
      LSR = self.registers["LSR"]
      # data ready handling
      if len(self.rx_queue) > 0:
        LSR[0] = Logic(1)

        # check if error is already propogated
        if self.rx_queue[0][1]:
          top_err = self.check_read_value(self.rx_queue[0][0])
          self.rx_queue[0][1] = False
          # TODO set it so it can go down after LSR reads it
          if top_err["parity_err"]:
            LSR[2] = Logic(1)

          if top_err["framing_err"]:
            LSR[3] = Logic(1)

          if top_err["break_intr"]:
            LSR[4] = Logic(1)

      else:
        LSR[0] = Logic(0)

      # TODO maybe 15 not sure
      if len(self.rx_queue) > 16:
        LSR[1] = Logic(1)
        # also pop to simulate it being dropped
        self.rx_queue.pop()
      
      # TODO maybe 0 not sure
      if len(self.tx_queue) == 0:
        LSR[6] = Logic(1)
      else:
        LSR[6] = Logic(0)

      if len(self.tx_queue) <= 1:
        LSR[5] = Logic(1)
      else:
        LSR[5] = Logic(0)

      if self.check_rx_q_errors():
        LSR[7] = Logic(1)

  def check_read_value(value):
    break_intr = 0
    framing_err = 0
    parity_err = 0

    return {"parity_err": parity_err, "framing_err": framing_err, "break_intr": break_intr}

  def check_rx_q_errors(self):
    """
      True if error, false if not
    """
    for value in self.rx_queue:
      res = self.check_read_value(value[0])
      if res["parity_err"] == 1 or res["framing_err"] == 1 or res["break_intr"] == 1:
        return True
      
    return False

  async def _run_msr_handling(self):
    MSR = self.registers["MSR"]
    prev_cts = Logic(1)
    prev_dsr = Logic(1)
    prev_dcd = Logic(1)
    prev_ri = Logic(1)
    while (True):
      await RisingEdge(self.clk)
      MSR[4] = self.cts_in
      MSR[5] = self.dsr_in
      MSR[6] = self.ri_in
      MSR[7] = self.dcd_in

      if prev_cts != self.cts_in:
        MSR[0] = Logic(1) 

      if prev_dcd != self.dcd_in:
        MSR[3] = Logic(1) 

      if prev_dsr != self.dsr_in:
        MSR[1] = Logic(1) 

      if prev_ri != self.ri_in:
        MSR[2] = Logic(1) 

      prev_cts = self.cts_in
      prev_dcd = self.dcd_in
      prev_dsr = self.dsr_in
      prev_ri = self.ri_in

  async def _run_write_tx_values(self):

    self.set_current_tx_out(Logic(1))

    value_to_write = []
    write_active = False
    bit_counter = 0
    baud_counter = 0
    while (True):
      await RisingEdge(self.modem_clk)

      if write_active:
        if bit_counter == len(value_to_write) - 1:
          write_active = False
          self.set_current_tx_out(value_to_write[bit_counter])
          self.tx_queue.pop(0)
        elif baud_counter == self.bits_per_clk:
          bit_counter += 1
          self.set_current_tx_out(value_to_write[bit_counter])
          baud_counter = 0
        else:
          baud_counter += 1
          
      elif len(self.tx_queue) > 0:
        value_to_write = self.assemble_write_value(self.tx_queue[0])
        write_active = True
        bit_counter = 0
        baud_counter = 0
        self.set_current_tx_out(value_to_write[bit_counter])
      else:
        self.set_current_tx_out(Logic(1))

  def assemble_write_value(self, value):
    data_size = int(self.registers["LCR"][1:0]) + 5
    stop_bit = int(self.registers["LCR"][2])
    parity_en = int(self.registers["LCR"][3])
    parity_even = int(self.registers["LCR"][4])
    parity_stick = int(self.registers["LCR"][5])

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

    return write_out

  async def _run_read_rx_values(self):
    '''
      Continaully reads values coming in from the rx side
    '''
    bits_read_in = []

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
    self.log.debug(f"bits per data frame = {bits_per_data_frame}")
    previous_value = 1
    sampled_mid_bit_value = None

    while (True):      
      await RisingEdge(self.modem_clk)
      await ReadOnly()
      self.log.debug(f"values_read : {values_read}")
      cur_value = self.dut.i_s_in_async.value  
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
          print("Bits read in:\n")
          self.log.debug("Stop bit state")
          pprint(bits_read_in)
          self.insert_value_being_rxd(bits_read_in)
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
          self.insert_value_being_rxd(bits_read_in)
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
          self.insert_value_being_rxd(bits_read_in)
          values_read += 1
          bits_read_in.clear()
          state = IDLE_STATE
          clk_in_bit_count = 0
        else:
          clk_in_bit_count += 1
      else:
        self.log.critical("read_values state machine broke")

      previous_value = cur_value
