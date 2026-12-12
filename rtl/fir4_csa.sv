// ECE 260A Lab 3 -- Architecture 2 (PROPOSED): carry-save (3:2) tree + one final adder
// Level 1: CSA(d1, d2, d3) -> sum vector s1, carry vector c1   (no carry propagation)
// Level 2: CSA(s1, c1, d4) -> sum vector s2, carry vector c2   (no carry propagation)
// Final:   S = s2 + c2  (single carry-propagate add; DC maps it to a fast adder)
// All vectors are 18 bits; arithmetic mod 2^18 is exact because the true sum < 2^18.
// NOTE: match the module/port names and reset style of the reference fir4rca.sv.
module fir4_csa (
  input  logic        clk,
  input  logic        reset,
  input  logic [15:0] A,
  output logic [17:0] S
);
  logic [15:0] d1, d2, d3, d4;           // 4-flop tapped delay line
  logic [17:0] x1, x2, x3, x4;           // zero-extended taps
  logic [17:0] s1, c1, s2, c2, sum;

  always_ff @(posedge clk) begin
    if (reset) begin
      d1 <= '0; d2 <= '0; d3 <= '0; d4 <= '0;
    end else begin
      d1 <= A; d2 <= d1; d3 <= d2; d4 <= d3;
    end
  end

  assign x1 = {2'b00, d1};
  assign x2 = {2'b00, d2};
  assign x3 = {2'b00, d3};
  assign x4 = {2'b00, d4};

  // 3:2 compressor level 1 (bitwise full adders)
  assign s1 = x1 ^ x2 ^ x3;
  assign c1 = ((x1 & x2) | (x1 & x3) | (x2 & x3)) << 1;

  // 3:2 compressor level 2
  assign s2 = s1 ^ c1 ^ x4;
  assign c2 = ((s1 & c1) | (s1 & x4) | (c1 & x4)) << 1;

  // single carry-propagate adder
  assign sum = s2 + c2;

  always_ff @(posedge clk) begin
    if (reset) S <= '0;
    else       S <= sum;
  end
endmodule
