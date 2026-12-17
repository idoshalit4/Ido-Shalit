`timescale 1ns/1ps

`include "Adder.v"
module Adder_tb_sv;
    localparam WIDTH = 32;

    logic [WIDTH-1:0] a;
    logic [WIDTH-1:0] b;
    logic [WIDTH-1:0] sum;

    //DUT:
    Adder #(.WIDTH(WIDTH)) dut (
        .a   (a),
        .b   (b),
        .sum (sum)
    );

    initial begin
        $dumpfile("adder_waves.vcd");
        $dumpvars(0, Adder_tb_sv);

        //system reset:
        a = 32'b0;
        b = 32'b0;
        #10;

        $monitor("Time = %0t | a = %h | b = %h | sum = %h", $time, a, b, sum);

        // Directed edge cases ($monitor prints each one)
        a = 32'h00000000; b = 32'h00000000; #10;   // 0 + 0 = 0
        a = 32'h00000001; b = 32'h00000001; #10;   // 1 + 1 = 2
        a = 32'hFFFFFFFF; b = 32'h00000001; #10;   // -1 + 1 -> wraps to 0
        a = 32'hFFFFFFFF; b = 32'hFFFFFFFF; #10;   // max + max -> wraps (mod 2^32)
        a = 32'h7FFFFFFF; b = 32'h00000001; #10;   // largest positive + 1 -> sign flips (expected, no cout here)

        $monitoroff;   // stop printing; the loop below prints only on errors

        for (int i = 0; i < 500; i++) begin
            a = $urandom;
            b = $urandom;
            #10;
            if (sum !== (a + b)) begin
                $display("ERROR: Test Failed for a=%h, b=%h, sum=%h, expected=%h", a, b, sum, a+b);
            end
        end

        $display("=== Adder Tests Completed ===");
        $finish;
    end
endmodule
