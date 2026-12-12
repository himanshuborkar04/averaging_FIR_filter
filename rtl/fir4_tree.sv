// ECE 260A Lab 3 -- Architecture 1: two-level adder tree
// S = (d1 + d2) + (d3 + d4); two adders run in parallel, then one final add.
// Unsigned 16-bit taps, 18-bit registered sum (max 4*65535 = 262140 < 2^18).
// NOTE: match the module/port names and reset style of the reference fir4rca.sv.
module fir4_tree (
  input  logic        clk,
  input  logic        reset,
  input  logic [15:0] A,
  output logic [17:0] S
);
  logic [15:0] d1, d2, d3, d4;   // 4-flop tapped delay line
  logic [16:0] p12, p34;          // level-1 partial sums
  logic [17:0] sum;

  always_ff @(posedge clk) begin
    if (reset) begin
      d1 <= '0; d2 <= '0; d3 <= '0; d4 <= '0;
    end else begin
      d1 <= A; d2 <= d1; d3 <= d2; d4 <= d3;
    end
  end

  assign p12 = {1'b0, d1} + {1'b0, d2};
  assign p34 = {1'b0, d3} + {1'b0, d4};
  assign sum = {1'b0, p12} + {1'b0, p34};

  always_ff @(posedge clk) begin
    if (reset) S <= '0;
    else       S <= sum;
  end
endmodule
