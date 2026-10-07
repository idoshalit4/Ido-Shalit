`timescale 1ns / 1ps

`include "Bit_Wise_Xor.v"

module bitwisexor_tb ();

    localparam WIDTH = 32;

    logic [WIDTH-1:0] a, b;
    logic [WIDTH-1:0] result;

    Bit_Wise_Xor dut(
        .a(a),
        .b(b),
        .result(result)
    );

    initial begin
       
        $dumpfile("waveform.vcd");
        $dumpvars(0, bitwisexor_tb); 

        a = 32'd0;
        b = 32'd0;

        $display("starting bitwise xor simulation");

        #10;

        a = 32'd5;
        b = 32'd4;

        #10;

        $display("time=%0t | a=%d, b=%d | result= %b", $time, a, b, result);
        $display("\nsimulation complete.");
        #10 $finish;
    end
    
endmodule