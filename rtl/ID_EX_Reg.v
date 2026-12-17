module ID_EX_Reg #(
    parameter WIDTH = 32
)(
    // Inputs:
    input clk,
    input rst,
    input [WIDTH - 1 : 0] pc_plus4_in,
    input RegDst_in,
    input ALUsrc_in,
    input [2:0] ALUop_in,
    input MemRead_in,
    input MemWrite_in,
    input branch_in,
    input RegWrite_in,
    input MemtoReg_in,
    input [WIDTH - 1 : 0] rs_data_in,
    input [WIDTH - 1 : 0] rt_data_in,
    input [WIDTH - 1 : 0] sign_extended_in,
    input [2:0] rs_addr_in,
    input [2:0] rt_addr_in,
    input [2:0] rd_addr_in,

    // Outputs:
    output reg [WIDTH - 1 : 0] pc_plus4_out,
    output reg RegDst_out,
    output reg ALUsrc_out,
    output reg [2:0] ALUop_out,
    output reg MemRead_out,
    output reg MemWrite_out,
    output reg branch_out,
    output reg RegWrite_out,
    output reg MemtoReg_out,
    output reg [WIDTH - 1 : 0] rs_data_out,
    output reg [WIDTH - 1 : 0] rt_data_out,
    output reg [WIDTH - 1 : 0] sign_extended_out,
    output reg [2:0] rs_addr_out,
    output reg [2:0] rt_addr_out,
    output reg [2:0] rd_addr_out
);


always @ (posedge clk) begin
    if (rst) begin
        // reset the outputs to 0 on reset:
        pc_plus4_out <= {WIDTH{1'b0}};
        RegDst_out <= 1'b0;
        ALUsrc_out <= 1'b0;
        ALUop_out <= 3'b000;
        MemRead_out <= 1'b0;
        MemWrite_out <= 1'b0;
        branch_out <= 1'b0;
        RegWrite_out <= 1'b0;
        MemtoReg_out <= 1'b0;
        rs_data_out <= {WIDTH{1'b0}};
        rt_data_out <= {WIDTH{1'b0}};
        sign_extended_out <= {WIDTH{1'b0}};
        rs_addr_out <= 3'b000;
        rt_addr_out <= 3'b000;
        rd_addr_out <= 3'b000;
    end else begin
        // otherwise, latch the inputs to the outputs on the rising edge of the clock:
        pc_plus4_out <= pc_plus4_in;
        RegDst_out <= RegDst_in;
        ALUsrc_out <= ALUsrc_in;
        ALUop_out <= ALUop_in;
        MemRead_out <= MemRead_in;
        MemWrite_out <= MemWrite_in;
        branch_out <= branch_in;
        RegWrite_out <= RegWrite_in;
        MemtoReg_out <= MemtoReg_in;
        rs_data_out <= rs_data_in;
        rt_data_out <= rt_data_in;
        sign_extended_out <= sign_extended_in;
        rs_addr_out <= rs_addr_in;
        rt_addr_out <= rt_addr_in;
        rd_addr_out <= rd_addr_in;
    end
end
endmodule