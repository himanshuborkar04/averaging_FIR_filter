# How to navigate this repo

Start with **README.md** for the plan and the recommendation. This file explains where everything lives and what each file is for.

## Folder map
```
ece260a-lab3/
├── README.md            ← start here: task, split, architectures, CSA recommendation, DC steps
├── NAVIGATION.md        ← this file: what every file is for
├── rtl/                 ← the designs (SystemVerilog) that go into Design Compiler
│   ├── fir4_tree.sv     ← Arch 1: adder tree, (d1+d2)+(d3+d4)
│   └── fir4_csa.sv      ← Arch 2 (PROPOSED): CSA 3:2 tree + one final adder
├── tb/
│   └── tb_fir4.sv       ← self-checking testbench; checks both designs vs a golden model
├── reports/
│   ├── reference/       ← Himanshu: power.rpt, qor.rpt, timing.rpt (ripple-carry)
│   └── proposed/        ← Adhithi: power_new.rpt, qor_new.rpt, timing_new.rpt (tree + CSA)
└── report/
    └── lab3_report.tex  ← final report (LaTeX); fill the [ ] placeholders, compile in Overleaf
```

## What each file is for
| File | Purpose | Who uses it |
|---|---|---|
| `rtl/fir4_tree.sv` | Comparison design: two parallel adders, then a final add | Adhithi (DC run 1) |
| `rtl/fir4_csa.sv` | Proposed design: two carry-save levels, then one fast adder | Adhithi (DC run 2) |
| `tb/tb_fir4.sv` | Confirms both designs give the correct sum (passes with 0 errors) | anyone, before synthesis |
| `reports/reference/` | Ripple-carry numbers for the Reference column of the table | Himanshu drops them here |
| `reports/proposed/` | Tree and CSA numbers for the Proposed column | Adhithi drops them here |
| `report/lab3_report.tex` | Final report: architecture, PPA table, conclusions, paths, contributions | Adhithi writes, Himanshu checks and submits |

## Workflow, in order
1. **Check the RTL works** (optional, already passing):
   `iverilog -g2012 -o tb_fir4 tb/tb_fir4.sv rtl/fir4_tree.sv rtl/fir4_csa.sv && vvp tb_fir4`
2. **Match the reference:** rename the module and ports in both `.sv` files to match `fir4rca.sv` exactly (and its reset style).
3. **Himanshu:** run the reference in DC and put the 3 reports in `reports/reference/`.
4. **Adhithi:** run DC once for each design and put the reports in `reports/proposed/`, prefixed with `tree_` or `csa_`.
5. **Fill the table** in `report/lab3_report.tex` (README lists which report line each number comes from).
6. **Write conclusions**, add the server paths and contributions, compile, and **one person submits** by Sat Dec 12, 11:59pm.

## Naming convention for reports
- Reference: `power.rpt`, `qor.rpt`, `timing.rpt`
- Tree: `tree_power.rpt`, `tree_qor.rpt`, `tree_timing.rpt`
- CSA: `csa_power.rpt`, `csa_qor.rpt`, `csa_timing.rpt`
