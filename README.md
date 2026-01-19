# UART 16550

16550 UART Project

## Description

UART transceiver and SerDes module. Based on [PC16550D](doc/PC16550D.pdf).

### Changes from Datasheet

- Only FIFO mode is implemented. FCR0 is unused as a result.
- A 300MHz clock is used. All register reads and writes are synchronous to that clock.
- A 18.432MHz strobe input (in 300MHz domain) replaces `rclk`.
- `baudout` is removed
- The data bus is separated into `dout` and `din`.
- Chip select is removed.
- Interrupts and registers don't clear on a read. New bits have been added that, when written high, clears an interrupt or register.
- It is not implementing Character (peek-poke / non-fifo) mode
- The Rx FIFO doesn't pop a value upon a read. A new "pop Rx FIFO" bit has been added.
- DDIS is removed as the data bus has been separated into `dout` and `din`.
- ADS is removed as register select will be stable for the duration of a read or write operation.
- OUT1 and OUT2 ommitted as they are GPIO.
- Writing 1 to the FCR4 register will pop the Rx FIFO value and clear CTI interrupt if the value popped puts the FIFO fill under the trigger level it will clear the RDA interrupt
- Writing any value to the MSR will clear the MSR interrupt
- Writing any value to the LSR will clear the LSR interrupt
- Writing 1 to FCR5 will clear the transmitter FIFO empty interrupt (self clearing)

Further details and other documentation is in `doc/`.
