"""Synthesize the grouped adder and the MiniCPU with Yosys + ABC (Nangate 45 nm).

Usage, from the syn folder:   python run_synth.py
Needs:  pip install yowasp-yosys==0.72.0.0.post1310   and   lib/nangate45.lib
        (NangateOpenCellLibrary_typical.lib from The-OpenROAD-Project/OpenROAD-flow-scripts,
        flow/platforms/nangate45/lib; it is not stored in this repository)
Output: netlist/*.v (gate-level Verilog) and the area / delay of each run.
The two memories are left as black boxes.
"""
import pathlib, re, shutil, subprocess, sys

HERE = pathlib.Path(__file__).resolve().parent
BUILD = HERE / "build"
STUBS = {
    "Instructions_Memory.v": '(* blackbox, keep *) module Instructions_Memory #(parameter WIDTH=32, parameter ADDR_WIDTH=8, parameter MEM_FILE="")(input [WIDTH-1:0] addr, output [WIDTH-1:0] instruction); endmodule\n',
    "Data_Memory.v": "(* blackbox, keep *) module Data_Memory #(parameter WIDTH=32, parameter ADDR_WIDTH=8)(input clk, input [WIDTH-1:0] addr, write_data, input MemWrite, MemRead, output [WIDTH-1:0] read_data); endmodule\n",
}
OPT = "strash; ifraig; scorr; st; if -g -K 6; st; dch; if -g -K 6; st; dch; map -B 0.9; topo; "
OPT_CPU = "strash; ifraig; st; if -g -K 6; st; if -g -K 6; st; if -g -K 6; st; dch; map -B 0.9; topo; "
KEEP = "strash; ifraig; map -B 0.9; topo; "
SIZE_WIRE = "buffer -c; upsize -c; dnsize -c; stime -c -p\n"
# name: (top module, ABC recipe). The fastest of the 8 recipes tried for each case.
RUNS = {
    "adder_as_written": ("Grouped_Adder_Nbit", KEEP + SIZE_WIRE),
    "adder_optimized": ("Grouped_Adder_Nbit", OPT + SIZE_WIRE),
    "cpu_as_written": ("MiniCPU", KEEP + SIZE_WIRE),
    "cpu_optimized": ("MiniCPU", OPT_CPU + SIZE_WIRE),
}

shutil.copytree(HERE.parent / "rtl", BUILD / "rtl", dirs_exist_ok=True)
for name, text in STUBS.items():
    (BUILD / "rtl" / name).write_text(text)
shutil.copy(HERE / "lib" / "nangate45.lib", BUILD / "cells.lib")
(BUILD / "io.constr").write_text("set_driving_cell BUF_X2\nset_load 10\n")
(HERE / "netlist").mkdir(exist_ok=True)

for name, (top, recipe) in RUNS.items():
    (BUILD / f"{name}.abc").write_text(recipe)
    (BUILD / f"{name}.ys").write_text(f"""read_verilog -Irtl rtl/{top}.v
synth -noabc -flatten -top {top}
check -assert
dfflibmap -liberty cells.lib
abc -liberty cells.lib -constr io.constr -script {name}.abc
opt_clean
stat -liberty cells.lib
write_verilog -noattr {name}.v
""")
    cmd = [sys.executable, "-c", "import yowasp_yosys,sys; sys.exit(yowasp_yosys.run_yosys(sys.argv[1:]))",
           "-q", "-l", f"{name}.log", f"{name}.ys"]
    subprocess.run(cmd, cwd=BUILD, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT)
    log = (BUILD / f"{name}.log").read_text(errors="replace")
    area = float(re.findall(r"Chip area.*?: ([\d.]+)", log)[-1])
    delay = float(re.findall(r"Delay = *([\d.]+) ps", log)[-1])
    shutil.copy(BUILD / f"{name}.v", HERE / "netlist" / f"{name}.v")
    print(f"{name:18} area {area:8.1f} um^2   logic delay {delay:7.1f} ps")
print("Clock period of the CPU, including registers:  python sta.py netlist/cpu_optimized.v")
