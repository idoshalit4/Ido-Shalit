`timescale 1ns/1ps

`include "Shift_Left_Unit.v"
module Shift_Left_Unit_tb_sv;
    localparam WIDTH = 32;
    

    logic [WIDTH-1:0] in;
    logic [WIDTH-1:0] out;

    //DUT:
   Shift_Left_Unit #(.WIDTH(WIDTH)) 
    dut (
    .in (in),
    .out(out)
    );
    
    initial begin
        $dumpfile("shift_left_unit_waves.vcd");
        $dumpvars(0, Shift_Left_Unit_tb_sv);
        
         //system reset:
        in = 32'b0;
        #10;

        $monitor("Time = %0t | in = %h | out = %h", $time, in, out);

        // Directed edge cases ($monitor prints each one)
        in = 32'h00000000; #10;   // zero - should remain zero
        in = 32'h00000001; #10;   // smallest positive - should become 0x00000004
        in = 32'h7FFFFFFF; #10;   // largest positive - should become 0xFFFFFFFC
        in = 32'h80000000; #10;   // most negative - should become 0x00000000
        in = 32'hFFFFFFFF; #10;   // -1 - should become 0xFFFFFFFC

        $monitoroff;

    for (int i = 0; i < 500; i++) begin

        in = $urandom;
        #10;
        if (out !== (in << 2)) begin
        $display("ERROR: Test Failed for in=%h, out=%h, expected=%h", in, out, in<<2);
      
        end
    end

        $display("=== Shift_Left_Unit Tests Completed ===");
        $finish;
    end
endmodule
