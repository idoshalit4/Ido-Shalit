`include "Full_Adder_1bit.v"
module Full_Adder_Nbit #(
    parameter WIDTH = 32
)(
    input [WIDTH-1:0] a, b,
    input sub,
    output  [WIDTH-1:0] sum,
    output  cout

);

//carry:
wire [WIDTH:0] c;

//wire for: b ^ sub input:
wire [WIDTH-1:0] b_final;

//(b ^ sub) for sub/add:
assign b_final = b ^ {WIDTH{sub}};
assign c[0] = sub;
assign cout = c[WIDTH];

//Bit chain: one Full_Adder_1bit per bit, built with a generate loop instead of hand-written instances
 genvar i ;
 generate
    for (i = 0; i<WIDTH; i=i+1) begin: full_adder_loop
        Full_Adder_1bit fa (.a(a[i]), .b(b_final[i]), .cin(c[i]), .cout(c[i+1]), .sum(sum[i]));
    end
 endgenerate  

endmodule