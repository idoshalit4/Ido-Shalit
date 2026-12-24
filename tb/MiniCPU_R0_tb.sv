`timescale 1ns/1ps

`include "MiniCPU.v"

// R0 is hardwired to zero: writes to it are ignored, at every distance from the write.
// The program is written directly into the instruction memory.
module MiniCPU_R0_tb_sv;

    logic clk;
    logic rst;
    int errors = 0;

    MiniCPU #(.MEM_FILE("tb/program.hex")) cpu (.clk(clk), .rst(rst));

    initial clk = 0;
    always #5 clk = ~clk;

    //instruction encoders:
    function automatic [31:0] add(input [2:0] rd, rs, rt);
        return {2'b00, rs, rt, rd, 3'b000, 18'b0};
    endfunction
    function automatic [31:0] lw(input [2:0] rt, input [15:0] imm, input [2:0] rs);
        return {2'b01, rs, rt, imm, 8'b0};
    endfunction
    function automatic [31:0] beq(input [2:0] rs, rt, input [15:0] off);
        return {2'b11, rs, rt, off, 8'b0};
    endfunction

    //R0 must hold 0 on every cycle after the reset:
    always @(posedge clk)
        if (!rst && cpu.rf.regs[0] !== 32'd0) begin
            $display("ERROR: Time = %0t | R0 = %h", $time, cpu.rf.regs[0]);
            errors++;
        end

    task automatic check(input int r, input [31:0] expected, input string what);
        if (cpu.rf.regs[r] !== expected) begin
            $display("ERROR %s: R%0d = %h, expected %h", what, r, cpu.rf.regs[r], expected);
            errors++;
        end
    endtask

    initial begin
        $dumpfile("minicpu_r0_waves.vcd");
        $dumpvars(0, MiniCPU_R0_tb_sv);

        rst = 1;
        #1;
        for (int i = 0; i < 256; i++) cpu.imem.memory[i] = 32'b0;   // nop = add R0,R0,R0
        cpu.dmem.memory[0] = 32'd5;

        cpu.imem.memory[0]  = lw (1, 0, 0);     // R1 = 5
        cpu.imem.memory[1]  = add(7, 1, 1);     // R7 = 10 (so R7 is known to be overwritten later)
        cpu.imem.memory[2]  = add(0, 1, 1);     // R0 <- 10, must be ignored
        cpu.imem.memory[3]  = add(2, 0, 1);     // distance 1: R2 = 0 + 5
        cpu.imem.memory[4]  = add(3, 0, 1);     // distance 2: R3 = 0 + 5
        cpu.imem.memory[5]  = add(4, 0, 1);     // distance 3: R4 = 0 + 5
        cpu.imem.memory[6]  = lw (0, 0, 0);     // R0 <- 5 from memory, must be ignored
        cpu.imem.memory[7]  = add(5, 0, 1);     // load-use on R0: R5 = 0 + 5
        cpu.imem.memory[8]  = 32'b0;            // nop, must not change R0
        cpu.imem.memory[9]  = beq(0, 0, 2);     // always taken, to index 12 (also flushes)
        cpu.imem.memory[10] = add(7, 7, 7);     // wrong path
        cpu.imem.memory[11] = add(7, 7, 7);     // wrong path
        cpu.imem.memory[12] = add(6, 7, 0);     // copy: R6 = 10
        cpu.imem.memory[13] = beq(0, 0, 16'hFFFF);  // HALT

        repeat (2) @(negedge clk);
        #1 rst = 0;
        repeat (40) @(posedge clk);
        #1;

        check(0, 32'd0,  "R0 stays zero");
        check(1, 32'd5,  "lw");
        check(2, 32'd5,  "distance 1");
        check(3, 32'd5,  "distance 2");
        check(4, 32'd5,  "distance 3");
        check(5, 32'd5,  "after lw to R0");
        check(6, 32'd10, "copy through R0");
        check(7, 32'd10, "wrong path flushed");

        if (errors == 0) $display("=== MiniCPU R0 Tests PASSED ===");
        else             $display("=== MiniCPU R0 Tests FAILED: %0d errors ===", errors);
        $finish;
    end

endmodule
