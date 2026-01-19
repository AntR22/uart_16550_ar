import cocotb
from cocotb.triggers import Timer
import os
import logging
from tb_uart_16550 import tb_uart_16550
from tb_model import *
from tb_monitor import *
from numpy import random

skip_tests = False

@cocotb.test(timeout_time=3, timeout_unit="ms", skip=skip_tests)
async def test_simple_tx(dut):
  """
    Tests simple transmit, with all 4 data sizes
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  log.debug(f"seed = {random.seed()}")
  #random.seed(210758)

  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.3)

  # 2 stop, 8 data, 1 parity odd no stick
  await tb.test_tx(host, modem, LogicArray("00001111"), data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0)

  # 2 stop, 7 data, 1 parity odd no stick
  await tb.test_tx(host, modem, LogicArray("00001110"), data_size=7, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0)

  # 2 stop, 6 data, 1 parity odd no stick
  await tb.test_tx(host, modem, LogicArray("00001101"), data_size=6, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0)

  # 2 stop, 5 data, 1 parity odd no stick
  await tb.test_tx(host, modem, LogicArray("00001100"), data_size=5, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0)
  
  # 1 stop, 8 data, 1 parity odd no stick
  await tb.test_tx(host, modem, LogicArray("00001011"), data_size=8, stop_bit=0, parity_en=1, parity_even=0, parity_stick=0)

  # 1 stop, 7 data, 1 parity odd no stick
  await tb.test_tx(host, modem, LogicArray("00001010"), data_size=7, stop_bit=0, parity_en=1, parity_even=0, parity_stick=0)
  
  # 1 stop, 6 data, 1 parity odd no stick
  await tb.test_tx(host, modem, LogicArray("00001001"), data_size=6, stop_bit=0, parity_en=1, parity_even=0, parity_stick=0)
  
  # 1 stop, 5 data, 1 parity odd no stick
  await tb.test_tx(host, modem, LogicArray("00001000"), data_size=5, stop_bit=0, parity_en=1, parity_even=0, parity_stick=0)

  # 1 stop, 8 data, 0 parity odd no stick
  await tb.test_tx(host, modem, LogicArray("00000011"), data_size=8, stop_bit=0, parity_en=0, parity_even=0, parity_stick=0)

  # 1 stop, 7 data, 0 parity odd no stick
  await tb.test_tx(host, modem, LogicArray("00000010"), data_size=7, stop_bit=0, parity_en=0, parity_even=0, parity_stick=0)

  # 1 stop, 6 data, 0 parity odd no stick
  await tb.test_tx(host, modem, LogicArray("00000001"), data_size=6, stop_bit=0, parity_en=0, parity_even=0, parity_stick=0)

  # 1 stop, 5 data, 0 parity odd no stick
  await tb.test_tx(host, modem, LogicArray("00000000"), data_size=5, stop_bit=0, parity_en=0, parity_even=0, parity_stick=0)

  # 1 stop, 8 data, 1 parity even no stick
  await tb.test_tx(host, modem, LogicArray("00011011"), data_size=8, stop_bit=0, parity_en=1, parity_even=1, parity_stick=0)

  # 1 stop, 7 data, 1 parity even no stick
  await tb.test_tx(host, modem, LogicArray("00011010"), data_size=7, stop_bit=0, parity_en=1, parity_even=1, parity_stick=0)

  # 1 stop, 6 data, 1 parity even no stick
  await tb.test_tx(host, modem, LogicArray("00011001"), data_size=6, stop_bit=0, parity_en=1, parity_even=1, parity_stick=0)
  
  # 1 stop, 5 data, 1 parity even no stick
  await tb.test_tx(host, modem, LogicArray("00011000"), data_size=5, stop_bit=0, parity_en=1, parity_even=1, parity_stick=0)

@cocotb.test(timeout_time=3, timeout_unit="ms", skip=skip_tests)
async def test_tx_extended(dut):
  """
    Tests more simple transmits with combinations not done previously 
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.3)

  # 2 stop, 8 data, 1 parity even no stick
  await tb.test_tx(host, modem, LogicArray("00011111"), data_size=8, stop_bit=1, parity_en=1, parity_even=1, parity_stick=0)

  # 2 stop, 7 data, 1 parity even no stick
  await tb.test_tx(host, modem, LogicArray("00011110"), data_size=7, stop_bit=1, parity_en=1, parity_even=1, parity_stick=0)

  # 2 stop, 6 data, 1 parity even no stick
  await tb.test_tx(host, modem, LogicArray("00011101"), data_size=6, stop_bit=1, parity_en=1, parity_even=1, parity_stick=0)

  # 2 stop, 5 data, 1 parity even no stick
  await tb.test_tx(host, modem, LogicArray("00011100"), data_size=5, stop_bit=1, parity_en=1, parity_even=1, parity_stick=0)
  
  # 2 stop, 8 data, 1 parity odd stick
  await tb.test_tx(host, modem, LogicArray("00101111"), data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=1)

  # 2 stop, 7 data, 1 parity odd stick
  await tb.test_tx(host, modem, LogicArray("00101110"), data_size=7, stop_bit=1, parity_en=1, parity_even=0, parity_stick=1)
  
  # 2 stop, 6 data, 1 parity odd stick
  await tb.test_tx(host, modem, LogicArray("00101101"), data_size=6, stop_bit=1, parity_en=1, parity_even=0, parity_stick=1)
  
  # 2 stop, 5 data, 1 parity odd stick
  await tb.test_tx(host, modem, LogicArray("00101100"), data_size=5, stop_bit=1, parity_en=1, parity_even=0, parity_stick=1)

  # 2 stop, 8 data, 1 parity even stick
  await tb.test_tx(host, modem, LogicArray("00111111"), data_size=8, stop_bit=1, parity_en=1, parity_even=1, parity_stick=1)

  # 2 stop, 7 data, 1 parity even stick
  await tb.test_tx(host, modem, LogicArray("00111110"), data_size=7, stop_bit=1, parity_en=1, parity_even=1, parity_stick=1)

  # 2 stop, 6 data, 1 parity even stick
  await tb.test_tx(host, modem, LogicArray("00111101"), data_size=6, stop_bit=1, parity_en=1, parity_even=1, parity_stick=1)

  # 2 stop, 5 data, 1 parity even stick
  await tb.test_tx(host, modem, LogicArray("00111100"), data_size=5, stop_bit=1, parity_en=1, parity_even=1, parity_stick=1)
  
@cocotb.test(timeout_time=3, timeout_unit="ms", skip=skip_tests)
async def test_break_bit_tx(dut):
  """
    Tests break bit enabled in transmit
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.3)

  # 2 stop, 8 data, 1 parity even no stick
  LCR = LogicArray("01011111")
  d_size = 8
  await tb.test_brk_bit_tx(host, modem, LCR, d_size, stop_bit=1, parity_en=1)

  # 2 stop, 7 data, 1 parity even no stick
  LCR = LogicArray("01011110")
  d_size = 7
  await tb.test_brk_bit_tx(host, modem, LCR, d_size, stop_bit=1, parity_en=1)
  
  # 2 stop, 6 data, 1 parity even no stick
  LCR = LogicArray("01011101")
  d_size = 6
  await tb.test_brk_bit_tx(host, modem, LCR, d_size, stop_bit=1, parity_en=1)

  # 2 stop, 5 data, 1 parity even no stick
  LCR = LogicArray("01011100")
  d_size = 5
  await tb.test_brk_bit_tx(host, modem, LCR, d_size, stop_bit=1, parity_en=1)

  # 2 stop, 8 data, 0 parity even no stick
  LCR = LogicArray("01000111")
  d_size = 8
  await tb.test_brk_bit_tx(host, modem, LCR, d_size, stop_bit=1, parity_en=1)

  # 2 stop, 7 data, 0 parity even no stick
  LCR = LogicArray("01000110")
  d_size = 7
  await tb.test_brk_bit_tx(host, modem, LCR, d_size, stop_bit=1, parity_en=1)

  # 2 stop, 6 data, 0 parity even no stick
  LCR = LogicArray("01000101")
  d_size = 6
  await tb.test_brk_bit_tx(host, modem, LCR, d_size, stop_bit=1, parity_en=1)

  # 2 stop, 5 data, 0 parity even no stick
  LCR = LogicArray("01000100")
  d_size = 5
  await tb.test_brk_bit_tx(host, modem, LCR, d_size, stop_bit=1, parity_en=1)

  await tb.wait(10)

@cocotb.test(timeout_time=3, timeout_unit="ms", skip=skip_tests)
async def test_break_bit_rx(dut):
  """
    Tests break bit enabled in receive
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.5)

  await host.write_to_internal_reg("IER", LogicArray("00001111"))

  # 2 stop, 8 data, 1 parity even no stick
  await tb.test_brk_bit_rx(host, modem, LogicArray("00011111"), data_size=8, stop_bit=1, parity_en=1)

  rd_val = await host.read_rbr(pop=True)
  lsr_val = await host.read_from_internal_reg("LSR")
  log.debug(f"lsr = {lsr_val} ")

  wr_value = await modem.write_correct_value()
  await tb.wait(10)
  
  # check assert is gone
  assert(lsr_val[4] == Logic(0))
  rd_value = await host.read_rbr(pop=True)  
  assert(wr_value == rd_value[(8 - 1):0])

  # 2 stop, 7 data, 1 parity even no stick
  await tb.test_brk_bit_rx(host, modem, LogicArray("00011110"), data_size=7, stop_bit=1, parity_en=1)

  # 2 stop, 6 data, 1 parity even no stick
  await tb.test_brk_bit_rx(host, modem, LogicArray("00011101"), data_size=6, stop_bit=1, parity_en=1)

  # 2 stop, 5 data, 1 parity even no stick
  await tb.test_brk_bit_rx(host, modem, LogicArray("00011100"), data_size=5, stop_bit=1, parity_en=1)

  # 2 stop, 8 data, 0 parity odd no stick
  await tb.test_brk_bit_rx(host, modem, LogicArray("00000111"), data_size=8, stop_bit=1, parity_en=0)

  # 2 stop, 7 data, 0 parity odd no stick
  await tb.test_brk_bit_rx(host, modem, LogicArray("00000110"), data_size=7, stop_bit=1, parity_en=0)

  # 2 stop, 6 data, 0 parity odd no stick
  await tb.test_brk_bit_rx(host, modem, LogicArray("00000101"), data_size=6, stop_bit=1, parity_en=0)

  # 2 stop, 5 data, 0 parity odd no stick
  await tb.test_brk_bit_rx(host, modem, LogicArray("00000100"), data_size=5, stop_bit=1, parity_en=0)

@cocotb.test(timeout_time=3, timeout_unit="ms", skip=skip_tests)
async def test_simple_rx(dut):
  """
    Does a simple receive and check output is correctly formatted and data is correct.
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.5)

  # 2 stop, 8 data, 1 parity odd no stick
  await tb.test_rx(host, modem, LogicArray("00001111"), data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0)

  # 2 stop, 7 data, 1 parity odd no stick
  await tb.test_rx(host, modem, LogicArray("00001110"), data_size=7, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0)

  # 2 stop, 6 data, 1 parity odd no stick
  await tb.test_rx(host, modem, LogicArray("00001101"), data_size=6, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0)

  # 2 stop, 5 data, 1 parity odd no stick
  await tb.test_rx(host, modem, LogicArray("00001100"), data_size=5, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0)

  #############################

  # 2 stop, 8 data, 1 parity even no stick
  await tb.test_rx(host, modem, LogicArray("00011111"), data_size=8, stop_bit=1, parity_en=1, parity_even=1, parity_stick=0)

  # 2 stop, 7 data, 1 parity even no stick
  await tb.test_rx(host, modem, LogicArray("00011110"), data_size=7, stop_bit=1, parity_en=1, parity_even=1, parity_stick=0)

  # 2 stop, 6 data, 1 parity even no stick
  await tb.test_rx(host, modem, LogicArray("00011101"), data_size=6, stop_bit=1, parity_en=1, parity_even=1, parity_stick=0)

  # 2 stop, 5 data, 1 parity even no stick
  await tb.test_rx(host, modem, LogicArray("00011100"), data_size=5, stop_bit=1, parity_en=1, parity_even=1, parity_stick=0)

  #############################

  # 2 stop, 8 data, 1 parity even with stick
  await tb.test_rx(host, modem, LogicArray("00111111"), data_size=8, stop_bit=1, parity_en=1, parity_even=1, parity_stick=1)

  # 2 stop, 7 data, 1 parity even with stick
  await tb.test_rx(host, modem, LogicArray("00111110"), data_size=7, stop_bit=1, parity_en=1, parity_even=1, parity_stick=1)

  # 2 stop, 6 data, 1 parity even with stick
  await tb.test_rx(host, modem, LogicArray("00111101"), data_size=6, stop_bit=1, parity_en=1, parity_even=1, parity_stick=1)

  # 2 stop, 5 data, 1 parity even with stick
  await tb.test_rx(host, modem, LogicArray("00111100"), data_size=5, stop_bit=1, parity_en=1, parity_even=1, parity_stick=1)

  #############################

  # 2 stop, 8 data, 1 parity even with stick
  await tb.test_rx(host, modem, LogicArray("00101111"), data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=1)

  # 2 stop, 7 data, 1 parity even with stick
  await tb.test_rx(host, modem, LogicArray("00101110"), data_size=7, stop_bit=1, parity_en=1, parity_even=0, parity_stick=1)

  # 2 stop, 6 data, 1 parity even with stick
  await tb.test_rx(host, modem, LogicArray("00101101"), data_size=6, stop_bit=1, parity_en=1, parity_even=0, parity_stick=1)

  # 2 stop, 5 data, 1 parity even with stick
  await tb.test_rx(host, modem, LogicArray("00101100"), data_size=5, stop_bit=1, parity_en=1, parity_even=0, parity_stick=1)

  await host.write_to_internal_reg("LCR",  LogicArray("00001111"))
  modem.alter_transfer_protocol(data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0)

  # write consecutive
  rdval1 = await modem.write_correct_value()
  rdval2 = await modem.write_correct_value()
  await tb.wait(10)
  rd_res1 = await host.read_rbr(pop=True)
  rd_res2 = await host.read_rbr(pop=True)
  assert(rdval1 == rd_res1[(7):0])
  assert(rdval2 == rd_res2[(7):0])

@cocotb.test(timeout_time=3, timeout_unit="ms", skip=skip_tests)
async def test_rx_extended(dut):
  """
    Checks more rx combinations not done previously
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.5)

  # fifo fill limit and clear
  FCR_write = LogicArray("10000111")
  await host.write_to_internal_reg("FCR", FCR_write)

  # 2 stop, 8 data, 1 parity odd stick
  await tb.test_rx(host, modem, LogicArray("00101111"), data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=1)

  # 2 stop, 7 data, 1 parity odd stick
  await tb.test_rx(host, modem, LogicArray("00101110"), data_size=7, stop_bit=1, parity_en=1, parity_even=0, parity_stick=1)

  # 2 stop, 6 data, 1 parity odd stick
  await tb.test_rx(host, modem, LogicArray("00101101"), data_size=6, stop_bit=1, parity_en=1, parity_even=0, parity_stick=1)

  # 2 stop, 5 data, 1 parity odd stick
  await tb.test_rx(host, modem, LogicArray("00101100"), data_size=5, stop_bit=1, parity_en=1, parity_even=0, parity_stick=1)

  ###################################

  # 2 stop, 8 data, 0 parity odd no stick
  await tb.test_rx(host, modem, LogicArray("00000111"), data_size=8, stop_bit=1, parity_en=0, parity_even=0, parity_stick=0)

  # 2 stop, 7 data, 0 parity odd no stick
  await tb.test_rx(host, modem, LogicArray("00000110"), data_size=7, stop_bit=1, parity_en=0, parity_even=0, parity_stick=0)

  # 2 stop, 6 data, 0 parity odd no stick
  await tb.test_rx(host, modem, LogicArray("00000101"), data_size=6, stop_bit=1, parity_en=0, parity_even=0, parity_stick=0)

  # 2 stop, 5 data, 0 parity odd no stick
  await tb.test_rx(host, modem, LogicArray("00000100"), data_size=5, stop_bit=1, parity_en=0, parity_even=0, parity_stick=0)

  ###################################

  # 1 stop, 8 data, 1 parity odd no stick
  await tb.test_rx(host, modem, LogicArray("00001011"), data_size=8, stop_bit=0, parity_en=1, parity_even=0, parity_stick=0)

  # 1 stop, 8 data, 1 parity even no stick
  await tb.test_rx(host, modem, LogicArray("00011011"), data_size=8, stop_bit=0, parity_en=1, parity_even=1, parity_stick=0)

  # 1 stop, 7 data, 1 parity even no stick
  await tb.test_rx(host, modem, LogicArray("00011010"), data_size=7, stop_bit=0, parity_en=1, parity_even=1, parity_stick=0)
  
  # 1 stop, 8 data, 0 parity odd no stick
  await tb.test_rx(host, modem, LogicArray("00000011"), data_size=8, stop_bit=0, parity_en=0, parity_even=0, parity_stick=0)  

  # 1 stop, 7 data, 0 parity odd no stick
  await tb.test_rx(host, modem, LogicArray("00000010"), data_size=7, stop_bit=0, parity_en=0, parity_even=0, parity_stick=0)

  # 1 stop, 6 data, 0 parity odd no stick
  await tb.test_rx(host, modem, LogicArray("00000001"), data_size=6, stop_bit=0, parity_en=0, parity_even=0, parity_stick=0)


@cocotb.test(timeout_time=3, timeout_unit="ms", skip=skip_tests)
async def test_rx_extended2(dut):
  """
    Checks more rx combinations not done previously
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.5)

  # set fifo fill limit and clear
  FCR_write = LogicArray("01000111")
  await host.write_to_internal_reg("FCR", FCR_write)

  # 2 stop, 8 data, 1 parity even stick
  await tb.test_rx(host, modem, LogicArray("00111111"), data_size=8, stop_bit=1, parity_en=1, parity_even=1, parity_stick=1)

  # 2 stop, 7 data, 1 parity even stick
  await tb.test_rx(host, modem, LogicArray("00111110"), data_size=7, stop_bit=1, parity_en=1, parity_even=1, parity_stick=1)

  # 2 stop, 6 data, 1 parity even stick
  await tb.test_rx(host, modem, LogicArray("00111101"), data_size=6, stop_bit=1, parity_en=1, parity_even=1, parity_stick=1)

  # 2 stop, 5 data, 1 parity even stick
  await tb.test_rx(host, modem, LogicArray("00111100"), data_size=5, stop_bit=1, parity_en=1, parity_even=1, parity_stick=1)


@cocotb.test(timeout_time=1, timeout_unit="ms", skip=skip_tests)
async def test_simple_read_write_registers(dut):
  """
    Tests all register read and writes are handled as expected
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  baud_divisor_value = 9

  divisor_array = LogicArray.from_unsigned(baud_divisor_value, 16)

  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=baud_divisor_value, baud_multiplier=14.5)

  # read back divosr latch
  await host.write_to_internal_reg("LCR", LogicArray("10000000"))
  read_ls = await host.read_from_internal_reg("LS")
  read_ms = await host.read_from_internal_reg("MS")
  assert(read_ls == divisor_array[7:0])
  assert(read_ms == divisor_array[15:8])

  LCR_write = LogicArray("00001111")
  await host.write_to_internal_reg("LCR", LCR_write)
  read_back = await host.read_from_internal_reg("LCR")
  assert(read_back == LCR_write)

  SCR_write = LogicArray("10100101")
  await host.write_to_internal_reg("SCR", SCR_write)
  read_back = await host.read_from_internal_reg("SCR")
  assert(read_back == SCR_write)

  FCR_write = LogicArray("11000111")
  await host.write_to_internal_reg("FCR", FCR_write)

  FCR_write = LogicArray("11000001")
  await host.write_to_internal_reg("FCR", FCR_write)

  read_back = await host.read_from_internal_reg("IIR")
  # no interrupts
  assert(read_back == LogicArray("11000001"))

  await host.write_to_internal_reg("IER", LogicArray("00001111"))
  read = await host.read_from_internal_reg("IER")
  assert(read == LogicArray("00001111"))


@cocotb.test(timeout_time=1, timeout_unit="ms", skip=skip_tests)
async def test_simple_modem_io_change(dut):
  """
    Tests modem input changes, associated interrupt and MSR, as well as MCR controlling outputs to modem 
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.5)

  msr_val = await host.read_from_internal_reg("MSR")

  assert(msr_val == LogicArray("00000000"))

  await host.write_to_internal_reg("LCR", LogicArray("00001111"))

  await host.write_to_internal_reg("IER", LogicArray("00001111"))

  await tb.wait(5)

  msr_val = await host.read_from_internal_reg("MSR")
  assert(msr_val == LogicArray("00000000"))

  modem.change_modem_input_values(dut, cts_val=Logic(0))

  await tb.wait(4)

  msr_val = await host.read_from_internal_reg("MSR")
  assert(msr_val == LogicArray("00010001"))

  modem.change_modem_input_values(dut, dsr_val=Logic(0))
  await tb.wait(4)

  msr_val = await host.read_from_internal_reg("MSR")
  assert(msr_val == LogicArray("00110011"))

  modem.change_modem_input_values(dut, dcd_val=Logic(0))
  await tb.wait(4)

  msr_val = await host.read_from_internal_reg("MSR")
  assert(msr_val == LogicArray("10111011"))

  modem.change_modem_input_values(dut, ri_val=Logic(0))
  await tb.wait(4)

  msr_val = await host.read_from_internal_reg("MSR")
  assert(msr_val == LogicArray("11111011"))

  modem.change_modem_input_values(dut, ri_val=Logic(1), dcd_val=Logic(1))
  await tb.wait(5)
  msr_val = await host.read_from_internal_reg("MSR")
  assert(msr_val == LogicArray("00111111"))

  modem.change_modem_input_values(dut, ri_val=Logic(0), dcd_val=Logic(0))
  await tb.wait(5)
  msr_val = await host.read_from_internal_reg("MSR")
  assert(msr_val == LogicArray("11111111"))

  # clear all status bits
  await host.write_MSR_intr_clr()

  await tb.wait(3)
  msr_val = await host.read_from_internal_reg("MSR")
  assert(msr_val == LogicArray("11110000"))

  await tb.wait(3)

  await host.write_to_internal_reg("MCR", LogicArray("00000011"))
  await tb.wait(5)
  assert(dut.o_rts.value == Logic(0))
  assert(dut.o_dtr.value == Logic(0))

  read = await host.read_from_internal_reg("MCR")
  assert(read == LogicArray("00000011"))

  await host.write_to_internal_reg("MCR", LogicArray("00000000"))
  await tb.wait(5)
  assert(dut.o_rts.value == Logic(1))
  assert(dut.o_dtr.value == Logic(1))

@cocotb.test(timeout_time=1, timeout_unit="ms", skip=skip_tests)
async def test_loopback_mode(dut):
  """
    Loopback mode testing
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.5)
  await host.write_MSR_intr_clr()

  msr_val = await host.read_from_internal_reg("MSR")

  assert(msr_val == LogicArray("00000000"))

  await host.write_to_internal_reg("MCR", LogicArray("00010011"))

  # s out should be disconnected
  assert(dut.o_s_out.value == Logic(1))

  msr_val = await host.read_from_internal_reg("MSR")

  await host.write_to_internal_reg("IER", LogicArray("00001000"))

  assert(msr_val == LogicArray("00000000"))

  await host.write_to_internal_reg("MCR", LogicArray("00010000"))

  await tb.wait(2)
  msr_val = await host.read_from_internal_reg("MSR")

  assert(msr_val == LogicArray("00110011"))
  assert(dut.o_intr.value == Logic(1))

  await host.write_to_internal_reg("MCR", LogicArray("00010011"))

  await tb.wait(2)
  msr_val = await host.read_from_internal_reg("MSR")

  assert(msr_val == LogicArray("00000011"))

  # clear intr
  await host.write_MSR_intr_clr()

  await tb.wait(2)
  msr_val = await host.read_from_internal_reg("MSR")

  assert(msr_val == LogicArray("00000000"))

  assert(dut.o_intr.value == Logic(0))

  await host.write_to_internal_reg("MCR", LogicArray("00010000"))

  await tb.wait(2)
  msr_val = await host.read_from_internal_reg("MSR")

  assert(msr_val == LogicArray("00110011"))
  assert(dut.o_intr.value == Logic(1))

  await tb.wait(2)

  await host.write_to_internal_reg("LCR", LogicArray("00101111"))
  to_transmit = LogicArray("10010001")
  await host.write_to_internal_reg("THR", to_transmit)
  await tb.wait(100)
  assert(dut.o_s_out.value == Logic(1))
  await Timer(8*12, "us")

  await host.write_to_internal_reg("LCR", LogicArray("00011110"))
  to_transmit1 = LogicArray("01001001")
  await host.write_to_internal_reg("THR", to_transmit1)
  await tb.wait(100)
  assert(dut.o_s_out.value == Logic(1))
  await Timer(8*12, "us")

  await host.write_to_internal_reg("LCR", LogicArray("00001101"))
  to_transmit2 = LogicArray("00101001")
  await host.write_to_internal_reg("THR", to_transmit2)
  await tb.wait(100)
  # check serial out is high
  assert(dut.o_s_out.value == Logic(1))
  await Timer(8*12, "us")

  await host.write_to_internal_reg("LCR", LogicArray("00001100"))
  to_transmit3 = LogicArray("00010001")
  await host.write_to_internal_reg("THR", to_transmit3)
  await tb.wait(100)
  # check serial out is high
  assert(dut.o_s_out.value == Logic(1))
  await Timer(8*12, "us")

  read_res = await host.read_rbr(True)

  assert(read_res == to_transmit)

  read_res = await host.read_rbr(True)
  
  assert(read_res == to_transmit1)

  read_res = await host.read_rbr(True)
  
  assert(read_res == to_transmit2)

  read_res = await host.read_rbr(True)
  
  assert(read_res == to_transmit3)

  # clear everything 
  await tb.reset()

  await tb.wait(5)
  await host.write_MSR_intr_clr()

@cocotb.test(timeout_time=3, timeout_unit="ms", skip=skip_tests)
async def test_interrupts(dut):
  """
    Tests interrupts and handling
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.3)

  await host.write_MSR_intr_clr()

  await host.write_to_internal_reg("IER", LogicArray("00001111"))
  await host.write_to_internal_reg("FCR",  LogicArray("00000001"))
  # need to wait for first baud clock (or else cant edge detect)
  await tb.wait(100)

  # 2 stop, 8 data, 1 parity even no stick
  # check lsr interrupt
  await tb.test_brk_bit_rx(host, modem, LogicArray("00011111"), data_size=8, stop_bit=1, parity_en=1, pop=False)

  lsr_val = await host.read_from_internal_reg("LSR")
  log.debug(f"lsr = {lsr_val} ")
  assert(lsr_val[4] == Logic(1))
  assert(lsr_val[0] == Logic(1))
  assert(dut.o_intr.value == Logic(1))
  # check iir val shows lsr as top interrupt
  await tb.wait(2)
  iir_val = await host.read_from_internal_reg("IIR")
  log.debug(f"iir = {iir_val} ")
  assert(iir_val == LogicArray("11000110"))
  await host.read_rbr(True)
  await host.write_LSR_intr_clr()
  await tb.wait(2)
  iir_val = await host.read_from_internal_reg("IIR")
  log.debug(f"iir = {iir_val} ")
  assert(iir_val == LogicArray("11000001"))

  # check thre interrupt
  await host.write_to_internal_reg("LCR", LogicArray("00001111"))
  max_value = 2 ** 8 - 1

  modem.alter_transfer_protocol(data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0)
  value = LogicArray.from_unsigned(random.randint(0, max_value), 8)

  log.debug(f"value = {value}")

  await host.write_to_internal_reg("THR", value)
  await tb.wait(3)
  lsr_val = await host.read_from_internal_reg("LSR")
  assert(lsr_val == LogicArray("00000000"))

  # wait for this buffer to empty
  await Timer(5000, "ns")
  lsr_val = await host.read_from_internal_reg("LSR")
  log.debug(f"lsr = {lsr_val} ")
  assert(lsr_val == LogicArray("00100000"))
  iir_val = await host.read_from_internal_reg("IIR")
  log.debug(f"iir = {iir_val} ")
  assert(iir_val == LogicArray("11000010"))  
  # wait for char to exit transmit shifter
  await Timer(90, "us")
  lsr_val = await host.read_from_internal_reg("LSR")
  log.debug(f"lsr = {lsr_val} ")
  assert(lsr_val == LogicArray("01100000"))
  assert(dut.o_intr.value == Logic(1))
  
  await host.write_FCR_intr_clr()
  await tb.wait(5)
  
  assert(dut.o_intr.value == Logic(0))
  iir_val = await host.read_from_internal_reg("IIR")
  log.debug(f"iir = {iir_val} ")
  assert(iir_val == LogicArray("11000001"))  
  lsr_val = await host.read_from_internal_reg("LSR")
  log.debug(f"lsr = {lsr_val} ")

  assert(lsr_val == LogicArray("01100000"))
  assert(dut.o_intr.value == Logic(0))
  
  # should fill up the rx fifo to above rda val of 1
  await tb.test_rx(host, modem, LogicArray("00001111"), data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0, pop=False)
  await tb.test_rx(host, modem, LogicArray("00001111"), data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0, pop=False)

  lsr_val = await host.read_from_internal_reg("LSR")
  iir_val = await host.read_from_internal_reg("IIR")
  log.debug(f"lsr = {lsr_val}, iir = {iir_val}")
  assert(lsr_val[0] == Logic(1))

  await host.read_rbr(True)
  await host.read_rbr(True)

  await host.write_LSR_intr_clr()
  await tb.wait(2)

  await tb.test_rx(host, modem, LogicArray("00001111"), data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0, pop=False)
  # wait for timeout interrupt
  await Timer(400, "us")
  lsr_val = await host.read_from_internal_reg("LSR")
  iir_val = await host.read_from_internal_reg("IIR")
  log.debug(f"TIMEOUT: lsr = {lsr_val}, iir = {iir_val}")

  await host.read_rbr(pop=True)
  lsr_val = await host.read_from_internal_reg("LSR")
  iir_val = await host.read_from_internal_reg("IIR")
  log.debug(f"lsr = {lsr_val}, iir = {iir_val}")

  # parity error line status
  await tb.test_rx(host, modem, LogicArray("00011111"), data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0, pop=False)

  lsr_val = await host.read_from_internal_reg("LSR")
  iir_val = await host.read_from_internal_reg("IIR")
  log.debug(f"lsr = {lsr_val}, iir = {iir_val}")
  assert(lsr_val[0] == Logic(1))
  assert(iir_val == LogicArray("11000110"))
  await host.read_rbr(True)
  await host.write_LSR_intr_clr()
  await tb.wait(2)
  lsr_val = await host.read_from_internal_reg("LSR")
  assert(lsr_val[0] == Logic(0))

  await host.write_to_internal_reg("THR", value)

  modem.change_modem_input_values(dut, cts_val=Logic(0))

  await tb.wait(4)

  msr_val = await host.read_from_internal_reg("MSR")
  assert(msr_val == LogicArray("00010001"))

  await tb.test_rx(host, modem, LogicArray("00001111"), data_size=8, stop_bit=1, parity_en=1, parity_even=0, parity_stick=0, pop=False)
  lsr_val = await host.read_from_internal_reg("LSR")
  iir_val = await host.read_from_internal_reg("IIR")
  log.debug(f"lsr = {lsr_val}, iir = {iir_val}")
  assert(lsr_val[0] == Logic(1))
  assert(iir_val == LogicArray("11000010"))
  await host.read_rbr(True)
  await host.write_LSR_intr_clr()

  await host.write_MSR_intr_clr()
  await host.write_FCR_intr_clr()

  await tb.wait(5)
  assert(dut.o_intr.value == Logic(0))
  # test with interrupts disabled
  await host.write_to_internal_reg("IER", LogicArray("00000000"))

  # test without changing Int enable
  modem.change_modem_input_values(dut, cts_val=Logic(0))

  await tb.wait(4)
  assert(dut.o_intr.value == Logic(0))
  iir_val = await host.read_from_internal_reg("IIR")
  assert(iir_val == LogicArray("11000001"))
  
@cocotb.test(timeout_time=6, timeout_unit="ms", skip=skip_tests)
async def test_fifo_fill(dut):
  """
    Test fifo fill for tx and rx
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.3)

  await host.write_to_internal_reg("IER", LogicArray("00001111"))
  await host.write_to_internal_reg("FCR",  LogicArray("00000001"))
  # need to wait for first baud clock (or else cant edge detect)
  await tb.wait(100)
  LCR = LogicArray("00011110")
  modem.alter_transfer_protocol(data_size=7, stop_bit=1, parity_en=1, parity_even=1, parity_stick=0)
  await host.write_to_internal_reg("LCR", LCR)
    
  tx_task = cocotb.start_soon(tb.multi_tx(host, modem, 17))
  # wait for register writing to finish
  await tb.wait(50)
  rx_task = cocotb.start_soon(tb.multi_rx(host, modem, 18))  

  await tx_task
  await rx_task
  await tb.wait(1)
  lsr = await host.read_from_internal_reg("LSR")
  iir = await host.read_from_internal_reg("IIR")
  assert(iir == LogicArray("11000110"))
  # overrun bit
  assert(lsr[1] == Logic(1))
  assert(dut.o_intr.value == Logic(1))
  await host.write_LSR_intr_clr()

  await host.write_to_internal_reg("FCR",  LogicArray("00001001"))
  
  tx_task = cocotb.start_soon(tb.multi_tx(host, modem, 17))
  # wait for register writing to finish
  await tb.wait(50)
  rx_task = cocotb.start_soon(tb.multi_rx(host, modem, 17))  
  await tb.wait(1)
  await tx_task
  await rx_task

@cocotb.test(timeout_time=2, timeout_unit="ms", skip=skip_tests)
async def test_false_start(dut):
  """
    Tests false start bits and pre start bit zero chains.
  """
  log_level     = "info"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.5)

  await host.write_to_internal_reg("IER", LogicArray("00001111"))
  await host.write_to_internal_reg("FCR",  LogicArray("00000001"))
  LCR = LogicArray("00011110")
  modem.alter_transfer_protocol(data_size=7, stop_bit=1, parity_en=1, parity_even=1, parity_stick=0)
  await host.write_to_internal_reg("LCR", LCR)

  # false start in middle of nothing
  await modem.write_false_start_bit(clocks_low=(9*6))

  await Timer(8, "us")
  # false start before an actual bit
  await modem.write_false_start_bit(clocks_low=(9*6))

  wval = await modem.write_correct_value()

  rval = await host.read_rbr(pop=True)
  assert(wval[6:0] == rval[6:0])

  # write bad start bit with correct value straight after, but the false start was only 10/16ths of a baud
  chain = [Logic(0)] * (9 * 2) + [Logic(1)] * (9 * 8)
  await modem.write_value_chains(chain)

  wval = await modem.write_correct_value()

  rval = await host.read_rbr(pop=True)
  assert(wval[6:0] == rval[6:0])

@cocotb.test(timeout_time=2, timeout_unit="ms", skip=skip_tests)
async def test_rx_errors(dut):
  """
    Tests frame and parity error handling on rx.
  """
  log_level     = "debug"
  # stop_at_error = True

  log_level = os.getenv('TB_LOG_LEVEL', log_level)
  log = logging.getLogger('cocotb.test')
  log.setLevel(log_level.upper())
  
  tb = tb_uart_16550(dut, log)

  host, modem = await tb.setup(baud_divisor_value=9, baud_multiplier=14.5)

  await host.write_to_internal_reg("IER", LogicArray("00001111"))
  await host.write_to_internal_reg("FCR",  LogicArray("00000001"))
  LCR = LogicArray("00011110")
  modem.alter_transfer_protocol(data_size=7, stop_bit=1, parity_en=1, parity_even=1, parity_stick=0)
  await host.write_to_internal_reg("LCR", LCR)

  pe_val = await modem.write_incorrect_value(parity_error=True)

  lsr = await host.read_from_internal_reg("LSR")
  iir = await host.read_from_internal_reg("IIR")
  assert(lsr == LogicArray("11100101"))
  assert(iir == LogicArray("11000110"))
  assert(dut.o_intr.value == Logic(1))

  rd_val = await host.read_rbr(pop=True)
  assert(rd_val[6:0] == pe_val[6:0])

  await host.write_LSR_intr_clr()

  fe_val = await modem.write_incorrect_value(frame_error=True)

  lsr = await host.read_from_internal_reg("LSR")
  iir = await host.read_from_internal_reg("IIR")
  assert(lsr == LogicArray("11101001"))
  assert(iir == LogicArray("11000110"))
  assert(dut.o_intr.value == Logic(1))
  
  rd_val = await host.read_rbr(pop=True)
  assert(rd_val[6:0] == fe_val[6:0])
  await host.write_LSR_intr_clr()
  