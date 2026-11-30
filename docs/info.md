## How it works

The core accumulates unsigned four-bit products into a ten-bit result. The result wraps modulo 1024. One full adder processes a single bit per enabled clock. Each of the four bits of B selects either zero or a shifted copy of A. The adder adds that partial product to the working total over ten clocks, least significant bit first. The controller commits the new result after all four rows. While busy, the previous result stays available.

## How to test

Hold START low and apply active-low reset across a rising clock edge. Enable the tile. Put A on UI[3:0] and B on UI[7:4]. Raise START (UIO[0]) across an enabled rising edge, then lower it. The chip samples the operands once. During the next 40 enabled rising edges BUSY (UIO[4]) is high until the last edge commits the result. DONE (UIO[5]) stays high until a new accepted start, clear, or reset. Read result bits 7:0 from UO and bits 9:8 from UIO[3:2]. Start edges observed while busy are ignored. When disabled, the registers hold except for reset.

To demonstrate accumulation, start with UI = 0x23, wait for DONE, and read 6. Repeat with UI = 0x22 and read 10. To clear the sum or cancel an operation, raise CLEAR (UIO[1]) across an enabled rising edge. Bring START low for an enabled edge before issuing a fresh start.

## External hardware

The design needs a clock and digital inputs and outputs.
