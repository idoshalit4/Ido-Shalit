module Bit_Wise_Or #(
    parameter WIDTH = 32
)(
    input [WIDTH-1:0] a,
    input [WIDTH-1:0] b,
    output  [WIDTH-1:0] result

);

assign result = a | b;


endmodule