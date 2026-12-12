# ECE 260A Lab 3: 4-Tap 16-bit Averaging FIR Filter

**Due:** Sat Dec 12, 11:59pm (Canvas). **Only one of us submits.** The report is 5 pages max.

## Task
Design the 4-input adder for a 4-tap FIR filter with unit coefficients. The input is A[15:0] and the output is S[17:0], with registered input and output. Synthesize it with Design Compiler in 65 nm at a **0.5 ns clock (2 GHz)**, and beat the ripple-carry reference on timing without a big penalty in power or area.

**Grading:** report and design reasoning 50%, results 40%, PPA improvement 10%.

## Split
| Who | Does |
|---|---|
| **Himanshu** | Runs the **ripple-carry reference** in DC and fills the Reference column |
| **Adhithi** | Synthesizes **two architectures** (adder tree and CSA tree), compares them, and writes the report |

## Architectures
| Architecture | Idea | Speed | Area/power |
|---|---|---|---|
| Ripple-carry chain (reference) | (((a+b)+c)+d), three adders in series | slowest | small |
| **Arch 1: adder tree** (`rtl/fir4_tree.sv`) | (a+b) and (c+d) in parallel, then one more add | about 2 adder delays | medium |
| **Arch 2: CSA tree (proposed)** (`rtl/fir4_csa.sv`) | two 3:2 carry-save levels reduce 4 numbers to 2, then **one** carry-propagate add | **fastest** | **small: best PPA** |

## Recommendation: CSA tree + one final adder
- Level 1: CSA(d1, d2, d3) gives a sum vector s1 and a carry vector c1, with no carry propagation.
- Level 2: CSA(s1, c1, d4) gives s2 and c2, again with no carry propagation.
- Final: S = s2 + c2, a single carry-propagate add that DC maps to a fast DesignWare adder.
- Each CSA level costs only about one full-adder (XOR) delay, so the critical path becomes **2 FA delays plus 1 fast adder**, instead of 3 chained adders (reference) or 2 adders (tree).
- **Why:** it removes most of the carry chain, which fixes the slack, without the area and power cost of Kogge–Stone. The rubric rewards speed *without* big power or area tradeoffs, and this is W&H Fig. 11.42(c), which the handout points to.

## Verification
`tb/tb_fir4.sv` is a self-checking testbench. It compares both architectures against a golden behavioral model on corner cases (all-max, all-zero, alternating bit patterns) and 20,000 random inputs.
```
iverilog -g2012 -o tb_fir4 tb/tb_fir4.sv rtl/fir4_tree.sv rtl/fir4_csa.sv && vvp tb_fir4
```
**Result: 0 errors.** The maximum sum (262,140) is correct in both designs.

**Before synthesis:** rename the module and ports to exactly match the reference `fir4rca.sv`, and match its reset style (synchronous or asynchronous). Inputs are treated as **unsigned** (the handout title says unsigned; 4 × 65535 fits in 18 bits).

## Running DC

**Reference (Himanshu):**
```
ee260afa21
mkdir -p ~/lab3 && cd ~/lab3
cp -r /home/linux/ieng6/ee260afa23/public/lab3_setup/run_dc_setup_reference/ .
cd run_dc_setup_reference
# in run_dc.tcl: change "ee260afa19" to "ee260afa23" (rtlPath + target library)
dc_shell -f run_dc.tcl
report_power > power.rpt
report_qor > qor.rpt
report_timing > timing.rpt
```

**Proposed (Adhithi), once per architecture:**
1. Make a `dc_proposed_design` folder and copy the reference contents into it.
2. Put the `.sv` in `rtl/`.
3. Update `rtlPath` in `run_dc.tcl`, and change `ee260afa19` to `ee260afa23`.
4. Run `dc_shell -f run_dc.tcl`, then save `power_new.rpt`, `qor_new.rpt` and `timing_new.rpt`.

## Where the table numbers come from
| Metric | Report line |
|---|---|
| Worst negative slack (ps) | `timing.rpt`: "slack" (ns × 1000) |
| Total power | `power.rpt`: "Total" |
| Leakage power | `power.rpt`: "Cell Leakage Power" |
| Combinational area | `qor.rpt`: "Combinational Area" |
| # combinational cells | `qor.rpt`: "Combinational Cell Count" |
| Total area | `qor.rpt`: "Design Area" |

## Report outline (`report/lab3_report.tex`)
1. Header: names and PIDs
2. Architecture (2 pages max): tree vs CSA, why CSA, block diagram, lessons, future work
3. Results: the PPA table (reference vs tree vs CSA, % change) and conclusions
4. File locations on the server (`.sv` and the three reports)
5. Contributions, one line each

## Repo layout
- `rtl/`: `fir4_tree.sv` and `fir4_csa.sv`
- `tb/`: self-checking testbench
- `reports/reference/` and `reports/proposed/`: DC reports
- `report/`: LaTeX report
