`timescale 1ns/1ps

`include "Instructions_Memory.v"
module Instructions_Memory_tb_sv;
    localparam WIDTH      = 32;
    localparam ADDR_WIDTH = 8;
    localparam NUM_WORDS  = 1 << ADDR_WIDTH;
    localparam PROG_LEN   = 6;                 // number of lines in im_test.hex

    logic [WIDTH-1:0] addr;
    logic [WIDTH-1:0] instruction;

    // reference copy of the test program, read from the same file
    logic [WIDTH-1:0] program_words [0:PROG_LEN-1];
    initial $readmemh("tb/im_test.hex", program_words);
    logic [WIDTH-1:0] expected;
    int errors = 0;

    //DUT: run vvp from the ALU_VSCODE folder so this path is found
    Instructions_Memory #(.WIDTH(WIDTH), .ADDR_WIDTH(ADDR_WIDTH), .MEM_FILE("tb/im_test.hex")) dut (
        .addr       (addr),
        .instruction(instruction)
    );

    task automatic check(input string tag);
        if (instruction !== expected) begin
            $display("ERROR [%s]: addr=%0d (0x%h) instruction=%h expected=%h", tag, addr, addr, instruction, expected);
            errors++;
        end
    endtask

    initial begin
        $dumpfile("instructions_memory_waves.vcd");
        $dumpvars(0, Instructions_Memory_tb_sv);

        // ---------- 1. byte addresses 0,4,8... give words 0,1,2... ----------
        for (int w = 0; w < PROG_LEN; w++) begin
            addr = w * 4; #1;
            expected = program_words[w];
            check("program word");
        end

        // ---------- 2. low 2 bits are ignored (addr 5,6,7 -> still word 1) ----------
        for (int b = 1; b < 4; b++) begin
            addr = 4 + b; #1;
            expected = program_words[1];
            check("low bits ignored");
        end

        // ---------- 3. words after the program are 0, not X ----------
        for (int w = PROG_LEN; w < NUM_WORDS; w++) begin
            addr = w * 4; #1;
            expected = '0;
            check("unused word = 0");
        end

        // ---------- 4. read is combinational: output follows addr with no clock ----------
        addr = 0;  #1; expected = program_words[0]; check("combinational");
        addr = 16; #1; expected = program_words[4]; check("combinational");

        if (errors == 0) $display("=== Instructions_Memory Tests PASSED ===");
        else             $display("=== Instructions_Memory Tests FAILED: %0d errors ===", errors);
        $finish;
    end
endmodule
