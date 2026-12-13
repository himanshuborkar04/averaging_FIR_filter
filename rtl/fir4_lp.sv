// ECE 260A Lab 3 -- Architecture 3: low-power 4:2 compressor + 16-bit parallel-prefix CPA
//
// Same ports, same registers (ar, br, cr, dr, s) and same synchronous reset as the reference.
// Before running DC: rename the module to the reference's module name and file name.
//
// Datapath (one level of compression, one 16-bit carry-propagate add):
//   1. 4:2 compressor row (mux-based, ~3 XOR delays). The horizontal carry `ci` does NOT
//      ripple: cout of bit i depends only on that bit's inputs, so every bit settles in
//      the same time. That balances the paths and cuts glitching.
//   2. sum bit 0 needs no adder: the carry row is zero at weight 0, so s[0] = s42[0].
//   3. The CPA only covers weights 1..16, a 16-bit (power-of-2) prefix adder with log2(16) = 4 levels.
//
// CPA parameter (pick the cheapest one that still meets 0.5 ns with WNS >= 0):
//   0 = behavioral '+'   (DC picks a DesignWare adder)
//   1 = Sklansky         (4 levels, 32 nodes, fanout up to 9)
//   2 = Han-Carlson      (5 levels, 32 nodes, fanout 2)        <- next try if BK misses 0.5 ns
//   3 = Brent-Kung       (7 levels, 26 nodes, fanout 2)        <- DEFAULT: smallest, lowest power
//   4 = Kogge-Stone      (4 levels, 49 nodes, fanout 2)        <- fastest, biggest
//
// CG parameter (experimental, see README): 0 = plain registers.
//   1 = data-driven clock gating of the upper H bits of the tap delay line. A register
//       slice is clocked only when its next value differs from its current value, so the
//       logic is still exactly equivalent.

// Latch-based integrated clock gate (glitch-free). For DC, the library ICG cell is better.
// TSMC 65 nm example: CKLNQD1 u (.CP(clk), .E(en), .TE(1'b0), .Q(gclk));
module icg (input clk, en, output gclk);
`ifdef LIB_ICG
  CKLNQD1 u (.CP(clk), .E(en), .TE(1'b0), .Q(gclk));
`else
  logic en_l;
  always_latch if (!clk) en_l = en;
  assign gclk = clk & en_l;
`endif
endmodule

// Parallel-prefix adder, carry-in = 0. r = x + y (N+1 bits).
module cpa_prefix #(parameter int N = 16, parameter int TYPE = 2)(
  input  logic [N-1:0] x, y,
  output logic [N  :0] r);
  localparam int L = $clog2(N);

  generate
  if (TYPE == 0) begin : g_beh
    assign r = {1'b0, x} + {1'b0, y};
  end else begin : g_pfx
    logic [N-1:0] G [0:2*L];   // G[k][i] / P[k][i]: group generate/propagate after level k
    logic [N-1:0] P [0:2*L];
    logic [N-1:0] Gf;          // Gf[i] = G[i:0] = carry out of bit i
    logic [N  :0] c;

    always_comb begin
      for (int k = 0; k <= 2*L; k++) begin G[k] = '0; P[k] = '0; end
      G[0] = x & y;
      P[0] = x ^ y;
      Gf   = '0;
      if (TYPE == 4) begin                                  // Kogge-Stone
        for (int l = 0; l < L; l++) begin
          G[l+1] = G[l]; P[l+1] = P[l];
          for (int i = 0; i < N; i++)
            if (i >= (1 << l)) begin
              G[l+1][i] = G[l][i] | (P[l][i] & G[l][i-(1<<l)]);
              P[l+1][i] = P[l][i] & P[l][i-(1<<l)];
            end
        end
        Gf = G[L];
      end else if (TYPE == 1) begin                         // Sklansky
        for (int l = 0; l < L; l++) begin
          G[l+1] = G[l]; P[l+1] = P[l];
          for (int i = 0; i < N; i++)
            if (i & (1 << l)) begin
              G[l+1][i] = G[l][i] | (P[l][i] & G[l][((i>>l)<<l)-1]);
              P[l+1][i] = P[l][i] & P[l][((i>>l)<<l)-1];
            end
        end
        Gf = G[L];
      end else if (TYPE == 3) begin                         // Brent-Kung
        for (int l = 0; l < L; l++) begin                   // up-sweep
          G[l+1] = G[l]; P[l+1] = P[l];
          for (int i = 0; i < N; i++)
            if (((i+1) % (2 << l)) == 0) begin
              G[l+1][i] = G[l][i] | (P[l][i] & G[l][i-(1<<l)]);
              P[l+1][i] = P[l][i] & P[l][i-(1<<l)];
            end
        end
        for (int l = L-2; l >= 0; l--) begin                // down-sweep
          G[2*L-1-l] = G[2*L-2-l]; P[2*L-1-l] = P[2*L-2-l];
          for (int i = 0; i < N; i++)
            if ((((i+1) % (2 << l)) == (1 << l)) && (i >= (2 << l))) begin
              G[2*L-1-l][i] = G[2*L-2-l][i] | (P[2*L-2-l][i] & G[2*L-2-l][i-(1<<l)]);
              P[2*L-1-l][i] = P[2*L-2-l][i] & P[2*L-2-l][i-(1<<l)];
            end
        end
        Gf = G[2*L-1];
      end else begin                                        // Han-Carlson (TYPE 2)
        G[1] = G[0]; P[1] = P[0];                           // level 0: odd bits pair up
        for (int i = 1; i < N; i += 2) begin
          G[1][i] = G[0][i] | (P[0][i] & G[0][i-1]);
          P[1][i] = P[0][i] & P[0][i-1];
        end
        for (int l = 1; l < L; l++) begin                   // Kogge-Stone on odd bits
          G[l+1] = G[l]; P[l+1] = P[l];
          for (int i = 1; i < N; i += 2)
            if (i >= (1 << l)) begin
              G[l+1][i] = G[l][i] | (P[l][i] & G[l][i-(1<<l)]);
              P[l+1][i] = P[l][i] & P[l][i-(1<<l)];
            end
        end
        G[L+1] = G[L]; P[L+1] = P[L];                       // last level: even bits
        for (int i = 2; i < N; i += 2)
          G[L+1][i] = G[L][i] | (P[L][i] & G[L][i-1]);
        Gf = G[L+1];
      end
    end

    always_comb begin
      c[0] = 1'b0;
      for (int i = 0; i < N; i++) c[i+1] = Gf[i];
      for (int i = 0; i < N; i++) r[i] = P[0][i] ^ c[i];
      r[N] = c[N];
    end
  end
  endgenerate
endmodule

// ================================================================ TOP
module fir4_lp #(parameter w = 16, parameter int CPA = 3, parameter int CG = 0, parameter int H = 8)(
  input                    clk,
                           reset,
  input        [w-1:0]     a,
  output logic [w+1:0]     s);

  logic [w-1:0] ar, br, cr, dr;

// ---------------------------------------------------------------- 4:2 compressor row
  logic [w-1:0] x1, x2, xx, s42, c42;   // c42[i] has weight i+1
  logic [w  :0] ci;                 // horizontal carry, ci[i+1] has weight i+1
  logic [w+1:0] sum;

  always_comb begin
    ci[0] = 1'b0;
    for (int i = 0; i < w; i++) begin
      x1[i]   = ar[i] ^ br[i];
      x2[i]   = cr[i] ^ dr[i];
      xx[i]   = x1[i] ^ x2[i];                // balanced XOR tree: 2 levels, arrives with ci
      ci[i+1] = x1[i] ? cr[i] : ar[i];        // = maj(ar,br,cr), independent of ci[i]
      s42[i]  = xx[i] ^ ci[i];
      c42[i]  = xx[i] ? ci[i] : dr[i];        // = maj(ar^br^cr, dr, ci)
    end
  end

// ---------------------------------------------------------------- 16-bit CPA, weights 1..w
  logic [w-1:0] opx, opy;
  logic [w  :0] r;
  assign opx = {ci[w], s42[w-1:1]};
  assign opy = c42;

  cpa_prefix #(.N(w), .TYPE(CPA)) u_cpa (.x(opx), .y(opy), .r(r));
  assign sum = {r, s42[0]};

// ---------------------------------------------------------------- registers (fixed by the lab)
  generate
  if (CG == 0) begin : g_plain
    always_ff @(posedge clk)
      if (reset) begin
        ar <= 'b0; br <= 'b0; cr <= 'b0; dr <= 'b0; s <= 'b0;
      end else begin
        ar <= a; br <= ar; cr <= br; dr <= cr; s <= sum;
      end
  end else begin : g_cg
    localparam int L = w - H;                  // low bits: always clocked
    logic [H-1:0] arh, brh, crh, drh;          // high bits: gated clocks
    logic [L-1:0] arl, brl, crl, drl;
    logic [3:0]   en, gclk;
    assign ar = {arh, arl}; assign br = {brh, brl};
    assign cr = {crh, crl}; assign dr = {drh, drl};

    // enable = "the slice would change" (or reset). Gating when D == Q is invisible.
    assign en[0] = reset | (a[w-1:L] != arh);
    assign en[1] = reset | (arh != brh);
    assign en[2] = reset | (brh != crh);
    assign en[3] = reset | (crh != drh);
    for (genvar k = 0; k < 4; k++) begin : g_icg
      icg u_icg (.clk(clk), .en(en[k]), .gclk(gclk[k]));
    end

    always_ff @(posedge clk)
      if (reset) begin
        arl <= 'b0; brl <= 'b0; crl <= 'b0; drl <= 'b0; s <= 'b0;
      end else begin
        arl <= a[L-1:0]; brl <= arl; crl <= brl; drl <= crl; s <= sum;
      end
    always_ff @(posedge gclk[0]) arh <= reset ? '0 : a[w-1:L];
    always_ff @(posedge gclk[1]) brh <= reset ? '0 : arh;
    always_ff @(posedge gclk[2]) crh <= reset ? '0 : brh;
    always_ff @(posedge gclk[3]) drh <= reset ? '0 : crh;
  end
  endgenerate
endmodule
