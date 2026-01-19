import cocotb
import os
import logging
from tb_uart_transmitter import *
from numpy import random
from math import floor


@cocotb.test(timeout_time=1, timeout_unit="ms", skip=False)
async def test_simple_tx(dut):
  """
    Does a simple transmit and check output is
    correctly formatted and data is correct with one stop bit and no parity.
  """
  log_level     = "debug"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  clocks_per_8_baud = 16 # not correct but higher takes too long 
  num_writes = 3

  tb = tb_tx(dut, log, '00001010', '00000001')

  rw_driver = tx_write_and_read_driver(dut, log, clocks_per_8_baud)

  await tb.start_clock()

  await tb.reset()

  tb.start_baud_8_in(clocks_per_8_baud)

  write_task = cocotb.start_soon(rw_driver.write_num_value(num_writes))
  
  read_task = cocotb.start_soon(rw_driver.read_values(num_writes))

  write_results = await write_task.join()
  read_results = await read_task.join()

  log.debug(f"Write values: {write_results}\nRead values: {read_results}")

  log.debug("Finished writing and reading, checking values")

  tb.is_list_frame_data_correct(write_results, read_results)

  tb.is_list_tx_frame_correct_format(read_results)

  tb.stop_baud_8_in()
  