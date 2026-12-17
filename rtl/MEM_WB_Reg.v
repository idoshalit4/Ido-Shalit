module MEM_WB_Reg #(
    parameter WIDTH = 32
)(
    // Inputs:
    input clk,
    input rst,
    input RegWrite_in,
    input MemtoReg_in,
    input [2:0] write_reg_addr_in,
    input [WIDTH - 1 : 0] read_data_in,
    input [WIDTH - 1 : 0] alu_result_in,

    //outputs:
    output reg RegWrite_out,
    output reg MemtoReg_out,
    output reg [2:0] write_reg_addr_out,
    output reg [WIDTH - 1 : 0] read_data_out,
    output reg [WIDTH - 1 : 0] alu_result_out
);

always @ (posedge clk) begin

    if (rst) begin

        // reset the outputs to 0 on reset:
        RegWrite_out <= 1'b0;
        MemtoReg_out <= 1'b0;
        write_reg_addr_out <= 3'b000;
        read_data_out <= {WIDTH{1'b0}};
        alu_result_out <= {WIDTH{1'b0}};

    end 
    else begin
        // otherwise, latch the inputs to the outputs on the rising edge of the clock:
        RegWrite_out <= RegWrite_in;
        MemtoReg_out <= MemtoReg_in;
        write_reg_addr_out <= write_reg_addr_in;
        read_data_out <= read_data_in;
        alu_result_out <= alu_result_in;
    end
end
    
endmodule