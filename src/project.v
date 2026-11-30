/*
 * Copyright (c) 2026 Ashwath Satish
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_ashwath_satish_bitserial_mac (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

  reg [9:0] result, work_sum;
  reg [7:0] aligned_a, term;
  reg [3:0] multiplier, bit_index;
  reg [1:0] row_index;
  reg carry, busy, done, prev_start;

  wire total_bit = work_sum[0];
  wire term_bit = term[0];
  wire sum_bit = total_bit ^ term_bit ^ carry;
  wire next_carry = (total_bit & term_bit) | (carry & (total_bit ^ term_bit));
  wire [9:0] shifted_sum = {sum_bit, work_sum[9:1]};

  assign uo_out = result[7:0];
  assign uio_out = {2'b00, done, busy, result[9:8], 2'b00};
  assign uio_oe = 8'b00111100;
  wire _unused = &{1'b0, uio_in[7:2]};

  always @(posedge clk) begin
    // Reset or clear the running total.
    if (!rst_n || (ena && uio_in[1])) begin
      result <= 0;
      work_sum <= 0;
      aligned_a <= 0;
      term <= 0;
      multiplier <= 0;
      bit_index <= 0;
      row_index <= 0;
      carry <= 0;
      busy <= 0;
      done <= 0;
      prev_start <= uio_in[0];
    end else if (ena) begin
      prev_start <= uio_in[0];
      if (busy) begin
        // Add one bit and shift the sum.
        work_sum <= shifted_sum;
        if (bit_index == 9) begin
          bit_index <= 0;
          carry <= 0;
          if (row_index == 3) begin
            result <= shifted_sum;
            busy <= 0;
            done <= 1;
          end else begin
            // Move to the next multiplier bit.
            row_index <= row_index + 1'b1;
            aligned_a <= aligned_a << 1;
            multiplier <= multiplier >> 1;
            term <= multiplier[1] ? (aligned_a << 1) : 8'd0;
          end
        end else begin
          bit_index <= bit_index + 1'b1;
          carry <= next_carry;
          term <= term >> 1;
        end
      end else if (uio_in[0] && !prev_start) begin
        // Capture operands on a new start edge.
        aligned_a <= {4'b0, ui_in[3:0]};
        multiplier <= ui_in[7:4];
        term <= ui_in[4] ? {4'b0, ui_in[3:0]} : 8'd0;
        work_sum <= result;
        bit_index <= 0;
        row_index <= 0;
        carry <= 0;
        busy <= 1;
        done <= 0;
      end
    end
  end

endmodule
