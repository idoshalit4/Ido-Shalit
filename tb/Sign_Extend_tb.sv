`timescale 1ns/1ps

`include "Sign_Extend.v"
module Sign_Extend_tb_sv;
    localparam WIDTH = 32;
    localparam IMM_WIDTH = 16;

    logic [IMM_WIDTH-1:0] imm16;
    logic [WIDTH-1:0] imm32;

    //DUT:
   Sign_Extend #(.WIDTH(WIDTH)) dut (
    .in (imm16),
    .out(imm32)
    );
    
    initial begin
        $dumpfile("sign_extend_waves.vcd");
        $dumpvars(0, Sign_Extend_tb_sv);
        
         //system reset:
        imm16 = 16'b0;

        $monitor("Time = %0t | imm16 = %h | imm32 = %h", $time, imm16, imm32);

        // Directed edge cases ($monitor prints each one)
        imm16 = 16'h0000; #10;   // zero
        imm16 = 16'h0001; #10;   // smallest positive
        imm16 = 16'h7FFF; #10;   // largest positive
        imm16 = 16'h8000; #10;   // most negative: sign bit flips
        imm16 = 16'hFFFF; #10;   // -1

        $monitoroff;   // stop printing; the loop below prints only on errors

        
        for (int i = 0; i < 2**IMM_WIDTH; i++) begin
            imm16 = i;
            #10;
            if(imm32 !== {{(WIDTH-IMM_WIDTH){imm16[IMM_WIDTH-1]}}, imm16}) begin
                $display("ERROR:Test Failed for imm16 = %b, imm32 = %b", imm16, imm32);
             end
         end
        
         $display("=== Sign_Extend Tests Completed ===");
         $finish;


    end
endmodule