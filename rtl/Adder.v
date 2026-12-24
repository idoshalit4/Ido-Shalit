`include "Grouped_Adder_Nbit.v"

// Plain adder (PC+4 and branch target), built from the same fast adder as the ALU.
module Adder #(
    parameter WIDTH =32
)(
    input [WIDTH-1:0] a,
    input [WIDTH-1:0] b,
    output [WIDTH-1:0] sum
);
    Grouped_Adder_Nbit #(.WIDTH(WIDTH)) add (.a(a), .b(b), .sub(1'b0), .sum(sum), .cout());
endmodule
