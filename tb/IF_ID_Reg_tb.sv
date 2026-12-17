`timescale 1ns/1ps

`include "IF_ID_Reg.v"
module IF_ID_Reg_tb_sv;
    localparam WIDTH = 32;

    logic             clk, rst;
    logic             IF_IDWrite, IF_Flush;
    logic [WIDTH-1:0] pc_plus4_in, instruction_in;
    logic [WIDTH-1:0] pc_plus4_out, instruction_out;

    logic [WIDTH-1:0] exp_pc, exp_instr;
    int errors = 0;

    //DUT:
    IF_ID_Reg #(.WIDTH(WIDTH)) dut (
        .clk            (clk),
        .rst            (rst),
        .IF_IDWrite     (IF_IDWrite),
        .IF_Flush       (IF_Flush),
        .pc_plus4_in    (pc_plus4_in),
        .instruction_in (instruction_in),
        .pc_plus4_out   (pc_plus4_out),
        .instruction_out(instruction_out)
    );

    // clock: period 10ns -> posedge at 5, 15, 25...
    initial clk = 0;
    always #5 clk = ~clk;

    task automatic check(input string tag);
        if (pc_plus4_out !== exp_pc || instruction_out !== exp_instr) begin
            $display("ERROR [%s] t=%0t: pc_plus4_out=%h (exp %h) instruction_out=%h (exp %h)",
                     tag, $time, pc_plus4_out, exp_pc, instruction_out, exp_instr);
            errors++;
        end
    endtask

    initial begin
        $dumpfile("if_id_reg_waves.vcd");
        $dumpvars(0, IF_ID_Reg_tb_sv);

        // ---------- 1. reset clears both outputs (reset wins over inputs) ----------
        rst = 1; IF_IDWrite = 1; IF_Flush = 0;
        pc_plus4_in = 32'hFFFF_FFFF; instruction_in = 32'hFFFF_FFFF;
        @(posedge clk); #1;
        exp_pc = '0; exp_instr = '0;
        check("reset");

        // ---------- 2. outputs hold until the next posedge ----------
        rst = 0; pc_plus4_in = 32'h0000_0004; instruction_in = 32'h1234_5678;
        #2; check("hold before edge");
        @(posedge clk); #1;
        exp_pc = 32'h0000_0004; exp_instr = 32'h1234_5678;
        check("latch on posedge");

        // ---------- 3. both fields move together, every cycle ----------
        for (int k = 0; k < 500; k++) begin
            pc_plus4_in    = $urandom;
            instruction_in = $urandom;
            @(posedge clk); #1;
            exp_pc = pc_plus4_in; exp_instr = instruction_in;
            check("random");
        end

        // ---------- 4. reset in the middle of a run ----------
        rst = 1;
        @(posedge clk); #1;
        exp_pc = '0; exp_instr = '0;
        check("mid-run reset");

        rst = 0;

        // ---------- 5. IF_IDWrite = 0 (stall): both outputs hold ----------
        pc_plus4_in = 32'h0000_0010; instruction_in = 32'hCAFE_0001;
        @(posedge clk); #1;
        exp_pc = 32'h0000_0010; exp_instr = 32'hCAFE_0001;
        check("load before stall");
        IF_IDWrite = 0;
        for (int k = 0; k < 5; k++) begin
            pc_plus4_in = $urandom; instruction_in = $urandom;
            @(posedge clk); #1;
            check("stall hold");
        end
        IF_IDWrite = 1;

        // ---------- 6. IF_Flush = 1: the instruction becomes a nop (all zeros) ----------
        pc_plus4_in = 32'h0000_0020; instruction_in = 32'hDEAD_BEEF;
        IF_Flush = 1;
        @(posedge clk); #1;
        exp_pc = '0; exp_instr = '0;
        check("flush");

        // ---------- 7. flush wins over IF_IDWrite = 0 (taken branch beats a stall) ----------
        IF_Flush = 0;
        @(posedge clk); #1;
        exp_pc = pc_plus4_in; exp_instr = instruction_in;
        check("after flush");
        IF_IDWrite = 0; IF_Flush = 1;
        @(posedge clk); #1;
        exp_pc = '0; exp_instr = '0;
        check("flush during stall");
        IF_IDWrite = 1; IF_Flush = 0;

        if (errors == 0) $display("=== IF_ID_Reg Tests PASSED ===");
        else             $display("=== IF_ID_Reg Tests FAILED: %0d errors ===", errors);
        $finish;
    end
endmodule
