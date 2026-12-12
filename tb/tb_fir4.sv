// Self-checking testbench: compares both architectures against a golden model.
`timescale 1ns/1ps
module tb_fir4;
  logic clk = 0, reset = 1;
  logic [15:0] A = 0;
  logic [17:0] S_tree, S_csa;
  logic [15:0] h1, h2, h3, h4;
  logic [17:0] S_gold;
  int errors = 0;

  fir4_tree u_tree (.clk(clk), .reset(reset), .A(A), .S(S_tree));
  fir4_csa  u_csa  (.clk(clk), .reset(reset), .A(A), .S(S_csa));

  always #0.25 clk = ~clk;   // 0.5 ns period (2 GHz)

  // golden model: same pipeline, behavioral sum
  always_ff @(posedge clk) begin
    if (reset) begin h1<=0; h2<=0; h3<=0; h4<=0; S_gold<=0; end
    else begin
      h1<=A; h2<=h1; h3<=h2; h4<=h3;
      S_gold <= h1 + h2 + h3 + h4;
    end
  end

  initial begin
    repeat (3) @(posedge clk);
    reset = 0;
    // corner cases: all max, all zero, alternating
    repeat (6) begin @(negedge clk); A = 16'hFFFF; end
    repeat (6) begin @(negedge clk); A = 16'h0000; end
    repeat (6) begin @(negedge clk); A = 16'hAAAA; @(negedge clk); A = 16'h5555; end
    // random
    repeat (20000) begin @(negedge clk); A = $urandom; end
    repeat (6) @(negedge clk);
    $display("DONE: %0d errors", errors);
    $finish;
  end

  always @(negedge clk) if (!reset) begin
    if (S_tree !== S_gold) begin errors++; if (errors<5) $display("TREE mismatch t=%0t gold=%0d got=%0d", $time, S_gold, S_tree); end
    if (S_csa  !== S_gold) begin errors++; if (errors<5) $display("CSA  mismatch t=%0t gold=%0d got=%0d", $time, S_gold, S_csa); end
  end

  // check max sum reached
  initial begin wait (S_gold == 18'd262140); $display("max sum 262140 reached: tree=%0d csa=%0d", S_tree, S_csa); end
endmodule
