module Shifter_Unit #(
    parameter WIDTH = 32
)(
    input [WIDTH-1:0] a,
    input direction, //1 for Left, 0 for Right
    output reg [WIDTH-1:0] result,
    output reg cout
);

always @(*) begin
    if (direction==1'b1) begin
        cout = a[WIDTH-1]; //saving MSB
        result = a << 1; //Left shift by 1 bit
    end
    else begin
        cout = a[0]; //saving LSB
        result = a >> 1; //Right shift by 1 bit
    end
end



    

    
endmodule