module Register_File #(
    parameter WIDTH = 32,
    parameter ADDR_WIDTH = 3   // 3 bits -> 8 registers (R0-R7)
)(
    input                       clk,
    input                       rst,
    input                       RegWrite,
    input  [ADDR_WIDTH-1:0]     rs_addr,
    input  [ADDR_WIDTH-1:0]     rt_addr,
    input  [ADDR_WIDTH-1:0]     write_register,
    input  [WIDTH-1:0]          write_data,
    output [WIDTH-1:0]          rs_data,
    output [WIDTH-1:0]          rt_data
);

    // the register array itself - 8 words of 32 bits
    reg [WIDTH-1:0] regs [0:(1<<ADDR_WIDTH)-1];

    integer i;
    always @(negedge clk) begin
        if (rst) begin
        for (i = 0; i < (1<<ADDR_WIDTH); i = i + 1) begin
            
                regs[i] <= {WIDTH{1'b0}};
            end
        end 
        else if (RegWrite) begin
            regs[write_register] <= write_data;
        end
        
    end
    assign rs_data = regs[rs_addr]; // combinational read, not inside any always block
    assign rt_data = regs[rt_addr]; // combinational read, not inside any always block

   

endmodule
