module Data_Memory #(
    parameter WIDTH  = 32,
    parameter ADDR_WIDTH = 8 // 8 bits -> 256 words of 32
)(
    input clk,
    input [WIDTH - 1:0] addr,
    input [WIDTH - 1:0] write_data,
    input MemWrite,
    input MemRead,
    output [WIDTH - 1:0] read_data
);

    reg [WIDTH - 1:0] memory[0:( 1 << ADDR_WIDTH) - 1]; // data memory

    integer i;
    
    initial begin
        
        for (i = 0; i < (1 << ADDR_WIDTH); i = i + 1) begin

            memory[i] = {WIDTH{1'b0}}; // clear everything first (no X in unused words)

        end
    end

    always @ (posedge clk) begin

        

        if (MemWrite) begin

            memory [ addr[ADDR_WIDTH + 1 : 2] ] <= write_data; // write data to memory

        end 

        
    end

   assign read_data = (MemRead) ? memory[ addr[ADDR_WIDTH + 1 : 2] ] : {WIDTH{1'b0}}; // read data from memory, or return 0 if not reading

endmodule