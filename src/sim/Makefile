# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0

# Makefile

# defaults
SIM ?= modelsim
TOPLEVEL_LANG ?= vhdl

COVERAGE += coverage save -onexit cov.ucdb
VCOM_ARGS += +cover=bcesft
VSIM_ARGS += -coverage

VHDL_SOURCES += $(PWD)/../common/vhdl_utils.vhd
VHDL_SOURCES += $(PWD)/../common/constants.vhd
VHDL_SOURCES += $(PWD)/../common/fifo_sync.vhd
VHDL_SOURCES += $(PWD)/../common/sync_sl.vhd
VHDL_SOURCES += $(PWD)/../baud_generator/baud_generator.vhd
VHDL_SOURCES += $(PWD)/../uart_receiver/deserialiser.vhd
VHDL_SOURCES += $(PWD)/../uart_receiver/rx_data_validate.vhd
VHDL_SOURCES += $(PWD)/../uart_receiver/rx_timing_control.vhd
VHDL_SOURCES += $(PWD)/../uart_receiver/uart_receiver.vhd
VHDL_SOURCES += $(PWD)/../uart_transmitter/serialiser.vhd
VHDL_SOURCES += $(PWD)/../uart_transmitter/tx_data_format.vhd
VHDL_SOURCES += $(PWD)/../uart_transmitter/tx_timing_control.vhd
VHDL_SOURCES += $(PWD)/../uart_transmitter/uart_transmitter.vhd
VHDL_SOURCES += $(PWD)/../uart_register_map/uart_register_map.vhd
VHDL_SOURCES += $(PWD)/../modem_controller/modem_controller.vhd
VHDL_SOURCES += $(PWD)/../interrupt_controller/interrupt_controller.vhd
VHDL_SOURCES += $(PWD)/../uart_16550.vhd

# use VHDL_SOURCES for VHDL files

# COCOTB_TOPLEVEL is the name of the toplevel module in your Verilog or VHDL file
COCOTB_TOPLEVEL = uart_16550

# COCOTB_TEST_MODULES is the basename of the Python test file(s)
COCOTB_TEST_MODULES = test_uart_16550

# include cocotb's make rules to take care of the simulator setup
include $(shell cocotb-config --makefiles)/Makefile.sim
