module Sign_Extend #(
    parameter WIDTH =32
)(
    input wire [15:0] in,
    output wire [WIDTH-1:0] out
);
    assign out = {{16{in[15]}},in};

endmodule