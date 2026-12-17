`timescale 1ns/1ps

`include "Data_Memory.v"
module Data_Memory_tb_sv;
    localparam WIDTH      = 32;
    localparam ADDR_WIDTH = 8;
    localparam NUM_WORDS  = 1 << ADDR_WIDTH;

    logic             clk;
    logic             MemWrite, MemRead;
    logic [WIDTH-1:0] addr, write_data;
    logic [WIDTH-1:0] read_data;

    // reference model: what each word SHOULD hold
    logic [WIDTH-1:0] model [0:NUM_WORDS-1];
    logic [WIDTH-1:0] expected;
    int errors = 0;

    //DUT:
    Data_Memory #(.WIDTH(WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) dut (
        .clk       (clk),
        .addr      (addr),
        .write_data(write_data),
        .MemWrite  (MemWrite),
        .MemRead   (MemRead),
        .read_data (read_data)
    );

    // clock: period 10ns -> posedge at 5, 15, 25...
    initial clk = 0;
    always #5 clk = ~clk;

    task automatic check(input string tag);
        if (read_data !== expected) begin
            $display("ERROR [%s] t=%0t: addr=%0d MemRead=%b read_data=%h expected=%h", tag, $time, addr, MemRead, read_data, expected);
            errors++;
        end
    endtask

    // one store (sw): set inputs after a posedge, the write happens on the next posedge
    task automatic store(input logic [WIDTH-1:0] a, input logic [WIDTH-1:0] d);
        @(negedge clk);
        MemWrite = 1; MemRead = 0; addr = a; write_data = d;
        @(posedge clk); #1;
        MemWrite = 0;
        model[a[ADDR_WIDTH+1:2]] = d;
    endtask

    initial begin
        $dumpfile("data_memory_waves.vcd");
        $dumpvars(0, Data_Memory_tb_sv);

        MemWrite = 0; MemRead = 0; addr = 0; write_data = 0;
        for (int w = 0; w < NUM_WORDS; w++) model[w] = '0;

        // ---------- 1. memory starts cleared (no X) ----------
        MemRead = 1;
        for (int w = 0; w < NUM_WORDS; w++) begin
            addr = w * 4; #1;
            expected = '0;
            check("initial zero");
        end

        // ---------- 2. sw then lw at byte addresses 0,4,8,... ----------
        for (int w = 0; w < 8; w++) store(w * 4, 32'hD0D0_0000 + w);
        MemRead = 1;
        for (int w = 0; w < 8; w++) begin
            addr = w * 4; #1;
            expected = 32'hD0D0_0000 + w;
            check("store/load");
        end

        // ---------- 3. write is synchronous: nothing changes before the edge ----------
        @(negedge clk);
        MemWrite = 1; MemRead = 1; addr = 40; write_data = 32'h1234_5678;
        #1; expected = '0;               check("before posedge (old value)");
        @(posedge clk); #1;
        expected = 32'h1234_5678;        check("after posedge (new value)");
        model[10] = 32'h1234_5678;
        MemWrite = 0;

        // ---------- 4. a stored value survives many cycles without writes ----------
        repeat (20) @(posedge clk);
        addr = 40; #1; expected = model[10]; check("value kept");
        addr = 0;  #1; expected = model[0];  check("value kept");

        // ---------- 5. MemWrite = 0 must NOT write ----------
        @(negedge clk);
        MemWrite = 0; addr = 4; write_data = 32'hDEAD_BEEF;
        @(posedge clk); #1;
        expected = model[1]; check("no write");

        // ---------- 6. MemRead = 0 -> output is 0 ----------
        MemRead = 0; addr = 4; #1;
        expected = '0; check("MemRead=0");
        MemRead = 1;

        // ---------- 7. 500 random stores / loads ----------
        for (int k = 0; k < 500; k++) begin
            @(negedge clk);
            MemWrite   = $urandom_range(0, 1);
            MemRead    = 1;
            addr       = $urandom_range(0, NUM_WORDS-1) * 4;
            write_data = $urandom;
            @(posedge clk); #1;
            if (MemWrite) model[addr[ADDR_WIDTH+1:2]] = write_data;
            expected = model[addr[ADDR_WIDTH+1:2]];
            check("random");
        end

        if (errors == 0) $display("=== Data_Memory Tests PASSED ===");
        else             $display("=== Data_Memory Tests FAILED: %0d errors ===", errors);
        $finish;
    end
endmodule
