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
    always @(posedge clk) begin
        if (rst) begin
        for (i = 0; i < (1<<ADDR_WIDTH); i = i + 1) begin
            
                regs[i] <= {WIDTH{1'b0}};
            end
        end 
        else begin
            // R0 is hardwired to zero: it is cleared on reset and has no write path.
            for (i = 1; i < (1<<ADDR_WIDTH); i = i + 1) begin
                if (RegWrite && write_register == i)
                    regs[i] <= write_data;
            end
        end

    end
    // Internal forwarding (WB -> ID): the write happens at the end of the cycle, so an
    // instruction that reads the register being written now gets the new value directly.
    wire bypass_rs = RegWrite && (write_register != 0) && (write_register == rs_addr);
    wire bypass_rt = RegWrite && (write_register != 0) && (write_register == rt_addr);

    assign rs_data = bypass_rs ? write_data : regs[rs_addr]; // combinational read
    assign rt_data = bypass_rt ? write_data : regs[rt_addr]; // combinational read

endmodule
