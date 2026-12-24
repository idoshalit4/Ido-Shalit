`timescale 1ns/1ps

`include "Register_File.v"

module Register_File_tb_sv;
    localparam WIDTH      = 32;
    localparam ADDR_WIDTH = 3;
    localparam NUM_REGS   = 1 << ADDR_WIDTH;   // 8 registers

    //inputs:
    logic clk;
    logic rst;
    logic RegWrite;
    logic [ADDR_WIDTH-1:0] rs_addr;
    logic [ADDR_WIDTH-1:0] rt_addr;
    logic [ADDR_WIDTH-1:0] write_register;
    logic [WIDTH-1:0] write_data;

    //outputs:
    logic [WIDTH-1:0] rs_data;
    logic [WIDTH-1:0] rt_data;

    //model: what every register SHOULD hold.
    //A memory has no formula like a+b, so the testbench keeps its own copy
    //and updates it on every reset / write it asks the DUT to do.
    logic [WIDTH-1:0] model [0:NUM_REGS-1];
    int errors = 0;

    //DUT:
    Register_File #(.WIDTH(WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) dut (
        .clk(clk),
        .rst(rst),
        .RegWrite(RegWrite),
        .rs_addr(rs_addr),
        .rt_addr(rt_addr),
        .write_register(write_register),
        .write_data(write_data),
        .rs_data(rs_data),
        .rt_data(rt_data)
    );

    //clock: period 10 -> posedge at 5, 15, 25...  negedge at 10, 20, 30...
    initial clk = 0;
    always #5 clk = ~clk;

    //stimulus block:
    initial begin

        $dumpfile("register_file_waves.vcd");
        $dumpvars(0, Register_File_tb_sv);

        //system reset:
        rst = 1;
        RegWrite = 0;
        write_register = 3'b0;
        write_data = 32'b0;
        rs_addr = 3'b0;
        rt_addr = 3'b0;
        for (int r = 0; r < NUM_REGS; r++) model[r] = 32'b0;

        $monitor("Time = %0t | rst = %b | RegWrite = %b | write_register = %0d | write_data = %h | rs_addr = %0d | rs_data = %h | rt_addr = %0d | rt_data = %h",
        $time, rst, RegWrite, write_register, write_data, rs_addr, rs_data, rt_addr, rt_data);

        $display("== Starting Tests For Register File ==");

        //Test 1: Reset clears all registers
        $display("Test 1: Reset");
        @(negedge clk); #1;            // one posedge has passed with rst = 1
        rst = 0;
        //Expected Result: every register = 0000_0000
        for (int r = 0; r < NUM_REGS; r++) begin
            rs_addr = r;
            rt_addr = NUM_REGS - 1 - r;  // port 2 reads in the opposite order
            #1;
            if (rs_data !== model[rs_addr] || rt_data !== model[rt_addr]) begin
                $display("ERROR In Test 1: rs_addr = %0d, rt_addr = %0d | Expected: rs_data = %h, rt_data = %h | Got: rs_data = %h, rt_data = %h",
                rs_addr, rt_addr, model[rs_addr], model[rt_addr], rs_data, rt_data);
                errors++;
            end
        end

        //Test 2: Write a different value into every register (the write to R0 is ignored)
        $display("Test 2: Write all registers");
        for (int r = 0; r < NUM_REGS; r++) begin
            @(posedge clk); #1;        // inputs change at the start of a cycle
            RegWrite = 1;
            write_register = r;
            write_data = 32'hA0A0_0000 + r;
            @(negedge clk); #1;        // between two write edges
            if (r != 0) model[r] = write_data;   // R0 is hardwired to zero
        end
        @(posedge clk); #1;
        RegWrite = 0;
        //Expected Result: register r = A0A0_000r, except R0 = 0
        for (int r = 0; r < NUM_REGS; r++) begin
            rs_addr = r;
            rt_addr = NUM_REGS - 1 - r;
            #1;
            if (rs_data !== model[rs_addr] || rt_data !== model[rt_addr]) begin
                $display("ERROR In Test 2: rs_addr = %0d, rt_addr = %0d | Expected: rs_data = %h, rt_data = %h | Got: rs_data = %h, rt_data = %h",
                rs_addr, rt_addr, model[rs_addr], model[rt_addr], rs_data, rt_data);
                errors++;
            end
        end

        //Test 3: RegWrite = 0 must NOT write
        $display("Test 3: No write when RegWrite = 0");
        @(posedge clk); #1;
        write_register = 3;
        write_data = 32'hDEAD_BEEF;    // RegWrite stays 0
        @(posedge clk); #1;            // a write edge passes
        rs_addr = 3;
        rt_addr = 3;
        #1;
        //Expected Result: register 3 still = A0A0_0003 (not DEAD_BEEF)
        if (rs_data !== model[3] || rt_data !== model[3]) begin
            $display("ERROR In Test 3: Expected: %h | Got: rs_data = %h, rt_data = %h", model[3], rs_data, rt_data);
            errors++;
        end

        //Test 4: Write and read the same register in the same cycle (WB -> ID bypass)
        $display("Test 4: Bypass in the write cycle, then the stored value");
        @(posedge clk); #1;
        RegWrite = 1;
        write_register = 5;
        write_data = 32'h1234_5678;
        rs_addr = 5;
        rt_addr = 4;
        #1;
        //Expected Result: rs gets the NEW value before it is stored, rt is not affected
        if (rs_data !== 32'h1234_5678 || dut.regs[5] !== model[5] || rt_data !== model[4]) begin
            $display("ERROR In Test 4 (bypass): rs_data = %h, stored = %h, rt_data = %h", rs_data, dut.regs[5], rt_data);
            errors++;
        end
        @(posedge clk); #1;            // the register file writes here
        RegWrite = 0;
        model[5] = 32'h1234_5678;
        #1;
        //Expected Result: the value is stored, with no bypass
        if (rs_data !== model[5]) begin
            $display("ERROR In Test 4 (stored): Expected: %h | Got: rs_data = %h", model[5], rs_data);
            errors++;
        end
        //Expected Result: a write to R0 is not bypassed
        RegWrite = 1; write_register = 0; write_data = 32'hFFFF_FFFF; rs_addr = 0; rt_addr = 0;
        #1;
        if (rs_data !== 0 || rt_data !== 0) begin
            $display("ERROR In Test 4 (R0): rs_data = %h, rt_data = %h", rs_data, rt_data);
            errors++;
        end
        RegWrite = 0;

        $monitoroff;   // stop printing; the tests below print only on errors

        //Test 5: 500 random cycles
        $display("=== Starting 500 Automated Randomized Verification For Register File ===");
        for (int i = 0; i < 500; i++) begin
            @(posedge clk); #1;
            RegWrite = $urandom_range(0, 1);
            write_register = $urandom_range(0, NUM_REGS-1);
            write_data = $urandom();
            rs_addr = $urandom_range(0, NUM_REGS-1);
            rt_addr = $urandom_range(0, NUM_REGS-1);
            @(negedge clk); #1;
            if (RegWrite && write_register != 0) model[write_register] = write_data;   // the model writes only if the DUT should
            if (rs_data !== model[rs_addr] || rt_data !== model[rt_addr]) begin
                $display("ERROR In Test 5: rs_addr = %0d, rt_addr = %0d | Expected: rs_data = %h, rt_data = %h | Got: rs_data = %h, rt_data = %h",
                rs_addr, rt_addr, model[rs_addr], model[rt_addr], rs_data, rt_data);
                errors++;
            end
        end

        //Test 6: Reset in the middle of a run clears everything again
        $display("Test 6: Reset in the middle of a run");
        @(posedge clk); #1;
        rst = 1;
        RegWrite = 0;                  // no pending write, so nothing is bypassed
        @(posedge clk); #1;            // the register file resets on posedge
        rst = 0;
        for (int r = 0; r < NUM_REGS; r++) model[r] = 32'b0;
        //Expected Result: every register = 0000_0000
        for (int r = 0; r < NUM_REGS; r++) begin
            rs_addr = r;
            rt_addr = NUM_REGS - 1 - r;
            #1;
            if (rs_data !== model[rs_addr] || rt_data !== model[rt_addr]) begin
                $display("ERROR In Test 6: rs_addr = %0d, rt_addr = %0d | Expected: rs_data = %h, rt_data = %h | Got: rs_data = %h, rt_data = %h",
                rs_addr, rt_addr, model[rs_addr], model[rt_addr], rs_data, rt_data);
                errors++;
            end
        end

        // End Of Simulation
        if (errors == 0) $display("=== Register File Tests PASSED ===");
        else             $display("=== Register File Tests FAILED: %0d errors ===", errors);
        $finish;
    end

endmodule
