`timescale 1ns/1ps

`include "PC.v"
module PC_tb_sv;
    localparam WIDTH = 32;

    logic             clk;
    logic             rst;
    logic             PCWrite;
    logic [WIDTH-1:0] pc_next;
    logic [WIDTH-1:0] pc;

    logic [WIDTH-1:0] expected;
    int errors = 0;

    //DUT:
    PC #(.WIDTH(WIDTH)) dut (
        .clk    (clk),
        .rst    (rst),
        .PCWrite(PCWrite),
        .pc_next(pc_next),
        .pc     (pc)
    );

    // clock: period 10ns -> posedge at 5, 15, 25...
    initial clk = 0;
    always #5 clk = ~clk;

    task automatic check(input string tag);
        if (pc !== expected) begin
            $display("ERROR [%s] t=%0t: pc=%h expected=%h", tag, $time, pc, expected);
            errors++;
        end
    endtask

    initial begin
        $dumpfile("pc_waves.vcd");
        $dumpvars(0, PC_tb_sv);

        // ---------- 1. reset -> PC = 0 ----------
        rst = 1; PCWrite = 1; pc_next = 32'hFFFF_FFFF;     // reset must win over pc_next
        @(posedge clk); #1;
        expected = '0;
        check("reset");

        // ---------- 2. PC holds its value between edges ----------
        rst = 0; pc_next = 32'h0000_0004;
        #2;                                   // input changed, no clock edge yet
        check("hold before edge");
        @(posedge clk); #1;
        expected = 32'h0000_0004;
        check("load on posedge");

        // ---------- 3. a normal PC+4 sequence ----------
        for (int k = 0; k < 10; k++) begin
            pc_next = pc + 4;
            @(posedge clk); #1;
            expected = expected + 4;
            check("pc+4 sequence");
        end

        // ---------- 4. a branch: jump to an arbitrary address ----------
        pc_next = 32'h0000_0100;
        @(posedge clk); #1;
        expected = 32'h0000_0100;
        check("branch");

        // ---------- 5. reset in the middle of a run ----------
        rst = 1; pc_next = 32'h0000_0200;
        @(posedge clk); #1;
        expected = '0;
        check("mid-run reset");
        rst = 0;

        // ---------- 6. 500 random values ----------
        for (int k = 0; k < 500; k++) begin
            pc_next = $urandom;
            @(posedge clk); #1;
            expected = pc_next;
            check("random");
        end

        // ---------- 7. PCWrite = 0 (stall): the PC holds its value ----------
        expected = pc;
        PCWrite = 0;
        for (int k = 0; k < 5; k++) begin
            pc_next = $urandom;
            @(posedge clk); #1;
            check("stall hold");
        end

        // ---------- 8. PCWrite back to 1: the PC loads again ----------
        PCWrite = 1; pc_next = 32'h0000_0040;
        @(posedge clk); #1;
        expected = 32'h0000_0040;
        check("stall release");

        // ---------- 9. reset wins over PCWrite = 0 ----------
        PCWrite = 0; rst = 1;
        @(posedge clk); #1;
        expected = '0;
        check("reset during stall");
        rst = 0; PCWrite = 1;

        if (errors == 0) $display("=== PC Tests PASSED ===");
        else             $display("=== PC Tests FAILED: %0d errors ===", errors);
        $finish;
    end
endmodule
