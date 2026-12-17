module EX_MEM_Reg #(
    parameter WIDTH = 32
)(
    // Inputs:
    input clk,
    input rst,
    input MemRead_in,
    input MemWrite_in,
    input branch_in,
    input RegWrite_in,
    input MemtoReg_in,
    input zero_in,
    input [2:0] write_reg_addr_in,
    input [WIDTH - 1 : 0] alu_result_in,
    input [WIDTH - 1 : 0] rt_data_in,
    input [WIDTH - 1 : 0] branch_target_in,
    

    // Outputs:
    output reg MemRead_out,
    output reg MemWrite_out,
    output reg branch_out,
    output reg RegWrite_out,
    output reg MemtoReg_out,
    output reg [2:0] write_reg_addr_out,
    output reg [WIDTH - 1 : 0] alu_result_out,
    output reg [WIDTH - 1 : 0] rt_data_out,
    output reg [WIDTH - 1 : 0] branch_target_out,
    output reg zero_out
);

always @ (posedge clk) begin

    if (rst) begin

        // reset the outputs to 0 on reset:
        write_reg_addr_out <= 3'b000;
        alu_result_out <= {WIDTH{1'b0}};
        rt_data_out <= {WIDTH{1'b0}};
        MemRead_out <= 1'b0;
        MemWrite_out <= 1'b0;
        branch_out <= 1'b0;
        RegWrite_out <= 1'b0;
        MemtoReg_out <= 1'b0;
        branch_target_out <= {WIDTH{1'b0}};
        zero_out <= 1'b0;

    end
     else begin
        // otherwise, latch the inputs to the outputs on the rising edge of the clock:
        write_reg_addr_out <= write_reg_addr_in;
        alu_result_out <= alu_result_in;
        rt_data_out <= rt_data_in;
        MemRead_out <= MemRead_in;
        MemWrite_out <= MemWrite_in;
        branch_out <= branch_in;
        RegWrite_out <= RegWrite_in;
        MemtoReg_out <= MemtoReg_in;
        branch_target_out <= branch_target_in;
        zero_out <= zero_in;
    end   
end 



endmodule 