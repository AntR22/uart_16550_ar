import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly, ReadWrite
from cocotb.types import LogicArray, Logic
from numpy import random
from pprint import pprint
from tb_uart_16550 import get_name_from_addr, get_addr
from tb_model import uart_model

class uart_monitor:
  def __init__(self, dut, log, modem_side_clk, start_checkers):
    self.dut = dut
    self.log = log
    self.model = uart_model(log, self.dut.clk, modem_side_clk, 16)
    self.modem_clk = modem_side_clk

    self.task = None
    self.reader = None
    self.log.debug("Init Monitor")
    if start_checkers:
      self.start()

  def start(self):
    self.log.debug("Starting Monitor")
    if self.task is not None:
      raise RuntimeError("Cannot start the monitor as it is running")
    if self.reader is not None:
      raise RuntimeError("Cannot start the monitor as it is running")
    
    self.task = cocotb.start_soon(self._run_monitor())
    self.task = cocotb.start_soon(self._run_read_values())
    self.log.debug("Finished Starting Monitor")

  def stop(self):
    self.log.debug("Stopping Monitor")
    if self.task is None:
      raise RuntimeError("Cannot stop the monitor as it was not running")
    self.task.cancel()
    self.task = None
    self.log.debug("Finished Stopping Monitor")

  async def _run_monitor(self):
    self.log.debug("Running Monitor")
    read = False
    read_addr = None

    while (True):
      await RisingEdge(self.dut.clk)
      await ReadOnly()
      self.model.update_inputs(self.dut)

      if read:
        assert(self.model.read_register(read_addr) == self.dut.o_d_out.value)
        read = False

      if self.dut.i_wr == 1:
        self.model.write_register(get_name_from_addr(self.dut.i_addr.value), self.dut.i_d_in.value)

      elif self.dut.i_rd == 1:
        read_addr = get_name_from_addr(self.dut.i_addr.value)
        read = True
