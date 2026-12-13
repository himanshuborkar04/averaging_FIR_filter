// ECE 260A Lab 3 -- Arch 3 (fast): 4:2 compressor + 16-bit Sklansky prefix adder, ONE flat module.
// Same ports (clk, reset, a, s), same registers (ar, br, cr, dr, s), same sync reset as the reference.
// Flat on purpose: run_dc.tcl uses -no_autoungroup, so a separate adder submodule blocks DC's
// cross-boundary optimization. CPA = 1: hand-built Sklansky (4 levels). CPA = 0: behavioral '+'
// (DC picks a DesignWare adder). Try both and keep the one with the better slack.
module fir4_lp #(parameter w = 16, parameter int CPA = 1)(
  input                    clk,
                           reset,
  input        [w-1:0]     a,
  output logic [w+1:0]     s);

  logic [w-1:0] ar, br, cr, dr;

  // ---------------- 4:2 compressor row: two FAs per bit, horizontal carry does not ripple
  logic [w-1:0] x3, s42, c42;
  logic [w  :0] ci;                       // ci[i+1] = maj(ar,br,cr) of bit i
  always_comb begin
    ci[0] = 1'b0;
    for (int i = 0; i < w; i++) begin
      x3[i]   = ar[i] ^ br[i] ^ cr[i];
      ci[i+1] = (ar[i] & br[i]) | (cr[i] & (ar[i] | br[i]));
      s42[i]  = x3[i] ^ dr[i] ^ ci[i];
      c42[i]  = (x3[i] & dr[i]) | (ci[i] & (x3[i] | dr[i]));   // weight i+1
    end
  end

  // ---------------- 16-bit CPA on weights 1..w (bit 0 of the carry row is always 0)
  logic [w-1:0] x, y;
  logic [w  :0] r;
  logic [w+1:0] sum;
  assign x = {ci[w], s42[w-1:1]};
  assign y = c42;

  localparam int L = $clog2(w);
  logic [w-1:0] G [0:L];
  logic [w-1:0] P [0:L];
  logic [w  :0] c;

  always_comb begin
    if (CPA == 0) begin
      r = {1'b0, x} + {1'b0, y};
      for (int k = 0; k <= L; k++) begin G[k] = '0; P[k] = '0; end
      c = '0;
    end else begin                        // Sklansky
      G[0] = x & y;
      P[0] = x ^ y;
      for (int l = 0; l < L; l++) begin
        G[l+1] = G[l]; P[l+1] = P[l];
        for (int i = 0; i < w; i++)
          if (i & (1 << l)) begin
            G[l+1][i] = G[l][i] | (P[l][i] & G[l][((i>>l)<<l)-1]);
            P[l+1][i] = P[l][i] & P[l][((i>>l)<<l)-1];
          end
      end
      c[0] = 1'b0;
      for (int i = 0; i < w; i++) c[i+1] = G[L][i];
      for (int i = 0; i < w; i++) r[i] = P[0][i] ^ c[i];
      r[w] = c[w];
    end
  end
  assign sum = {r, s42[0]};

  // ---------------- registers (unchanged from the reference)
  always_ff @(posedge clk)
    if (reset) begin
      ar <= 'b0; br <= 'b0; cr <= 'b0; dr <= 'b0; s <= 'b0;
    end else begin
      ar <= a; br <= ar; cr <= br; dr <= cr; s <= sum;
    end
endmodule
