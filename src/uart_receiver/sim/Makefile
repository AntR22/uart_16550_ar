# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0

# Makefile

# defaults
SIM ?= modelsim
TOPLEVEL_LANG ?= vhdl

VHDL_SOURCES += $(PWD)/../../common/vhdl_utils.vhd
VHDL_SOURCES += $(PWD)/../../common/fifo_sync.vhd
VHDL_SOURCES += $(PWD)/../../common/sync_sl.vhd
VHDL_SOURCES += $(PWD)/../deserialiser.vhd
VHDL_SOURCES += $(PWD)/../rx_data_validate.vhd
VHDL_SOURCES += $(PWD)/../rx_timing_control.vhd
VHDL_SOURCES += $(PWD)/../uart_receiver.vhd

# use VHDL_SOURCES for VHDL files

# COCOTB_TOPLEVEL is the name of the toplevel module in your Verilog or VHDL file
COCOTB_TOPLEVEL = uart_receiver

# COCOTB_TEST_MODULES is the basename of the Python test file(s)
COCOTB_TEST_MODULES = test_uart_receiver

# include cocotb's make rules to take care of the simulator setup
include $(shell cocotb-config --makefiles)/Makefile.sim
