`include "PC.v"
`include "Adder.v"
`include "Instructions_Memory.v"
`include "IF_ID_Reg.v"
`include "Control_Unit.v"
`include "Register_File.v"
`include "Sign_Extend.v"
`include "ID_EX_Reg.v"
`include "Shift_Left_Unit.v"
`include "ALU.v"
`include "EX_MEM_Reg.v"
`include "Data_Memory.v"
`include "MEM_WB_Reg.v"

module MiniCPU #(
    parameter WIDTH = 32,
    parameter MEM_FILE = "program.hex"
)(
    input clk,
    input rst
);

localparam REG_ADDR_WIDTH = 3;

wire [WIDTH - 1 : 0] if_pc;
wire [WIDTH - 1 : 0] if_pc_next;
wire [WIDTH - 1 : 0] if_pc_plus4;
wire [WIDTH - 1 : 0] if_instruction;

//these two get their value later in the MEM stage:
wire [WIDTH - 1 : 0] mem_branch_target;
wire mem_PCSrc;

//PC MUX:
assign if_pc_next = (mem_PCSrc) ? mem_branch_target : if_pc_plus4;

PC #(.WIDTH(WIDTH)) pc_reg (
    .clk(clk),
    .rst(rst),
    .pc_next (if_pc_next),
    .pc (if_pc)
);

Adder #(.WIDTH (WIDTH)) pc_plus4_adder (
    .a (if_pc),
    .b (32'd4), // 4 const
    .sum ( if_pc_plus4 )
);

Instructions_Memory #(  .WIDTH (WIDTH), .ADDR_WIDTH(8), .MEM_FILE(MEM_FILE) ) imem (
    .addr (if_pc),
    .instruction (if_instruction)
);

//IF_ID PIPELINE REGISTER:
wire [WIDTH-1:0] id_pc_plus4;
wire [WIDTH-1:0] id_instruction;

IF_ID_Reg #(.WIDTH(WIDTH)) if_id_reg(
    .clk(clk),
    .rst(rst),
    .pc_plus4_in (if_pc_plus4),
    .instruction_in (if_instruction),
    .pc_plus4_out (id_pc_plus4),
    .instruction_out (id_instruction)
);

wire [WIDTH - 1 : 0] id_rs_data;
wire [WIDTH - 1 : 0] id_rt_data;
wire [WIDTH - 1 : 0] id_sign_extended;
wire [REG_ADDR_WIDTH - 1 : 0] id_rt_addr;
wire [REG_ADDR_WIDTH - 1 : 0] id_rd_addr;
wire id_RegDst ;
wire id_ALUsrc ;
wire id_MemtoReg ;
wire id_RegWrite ;
wire id_MemRead ;
wire id_MemWrite;
wire id_Branch ;
wire [2:0] id_ALUop ;

assign id_rt_addr = id_instruction[26:24];
assign id_rd_addr = id_instruction[23:21];



Control_Unit control_u (
    .opcode (id_instruction[31:30]),
    .funct (id_instruction[20:18]),
    .RegDst (id_RegDst),
    .ALUsrc (id_ALUsrc),
    .MemtoReg (id_MemtoReg),
    .RegWrite (id_RegWrite),
    .MemRead (id_MemRead),
    .MemWrite (id_MemWrite) ,
    .Branch (id_Branch),
    .ALUop (id_ALUop)

);

//these two get their value in WB stage:
wire [REG_ADDR_WIDTH - 1 : 0] wb_write_reg_addr_out;
wire [WIDTH - 1 : 0] wb_write_data;
wire wb_RegWrite_out;

Register_File #(.WIDTH (WIDTH) , .ADDR_WIDTH (3)) rf (
    .clk (clk) , 
    .rst (rst) , 
    .RegWrite (wb_RegWrite_out) , 
    .rs_addr (id_instruction[29:27]) , 
    .rt_addr (id_instruction[26:24]) ,
    .write_register (wb_write_reg_addr_out) ,
    .write_data (wb_write_data) ,
    .rs_data (id_rs_data) ,
    .rt_data (id_rt_data)
) ;

Sign_Extend # (.WIDTH (WIDTH)) sign_ext (
    .in (id_instruction[23:8]) ,
    .out (id_sign_extended)
) ;

//ID_EX PIPELINE REGISTER:
wire [WIDTH - 1 : 0] ex_pc_plus4;
wire [WIDTH - 1 : 0] ex_rs_data;
wire [WIDTH - 1 : 0] ex_rt_data;
wire [WIDTH - 1 : 0] ex_sign_extended;
wire [REG_ADDR_WIDTH - 1 : 0] ex_rt_addr;
wire [REG_ADDR_WIDTH - 1 : 0] ex_rd_addr;
wire ex_RegDst ;
wire ex_ALUsrc ;
wire ex_MemtoReg ;
wire ex_RegWrite ;
wire ex_MemRead ;
wire ex_MemWrite;
wire ex_Branch ;
wire [2:0] ex_ALUop ;


ID_EX_Reg #( .WIDTH (WIDTH)) id_ex (
    //inputs:
    .clk(clk) ,
    .rst (rst) ,
    .pc_plus4_in (id_pc_plus4) ,
    .RegDst_in (id_RegDst) ,
    .ALUsrc_in (id_ALUsrc) ,
    .ALUop_in (id_ALUop) ,
    .MemRead_in (id_MemRead) ,
    .MemWrite_in (id_MemWrite) ,
    .branch_in (id_Branch) ,
    .RegWrite_in (id_RegWrite) ,
    .MemtoReg_in (id_MemtoReg) ,
    .rs_data_in (id_rs_data) ,  
    .rt_data_in (id_rt_data) ,
    .sign_extended_in (id_sign_extended) ,
    .rt_addr_in (id_rt_addr) ,
    .rd_addr_in (id_rd_addr) ,

    //outputs:
    .pc_plus4_out (ex_pc_plus4) ,
    .RegDst_out (ex_RegDst) ,
    .ALUsrc_out (ex_ALUsrc) ,
    .ALUop_out (ex_ALUop) ,
    .MemRead_out (ex_MemRead) ,
    .MemWrite_out (ex_MemWrite) ,
    .branch_out (ex_Branch) ,
    .RegWrite_out (ex_RegWrite) ,
    .MemtoReg_out (ex_MemtoReg) ,
    .rs_data_out (ex_rs_data) ,
    .rt_data_out (ex_rt_data) ,
    .sign_extended_out (ex_sign_extended) ,
    .rt_addr_out (ex_rt_addr) ,
    .rd_addr_out (ex_rd_addr)
) ;

wire [WIDTH - 1 : 0] ex_shifted_sign_extended;
wire [WIDTH - 1 : 0] ex_branch_target;
wire [WIDTH - 1 : 0] ex_alu_input_b;
wire [WIDTH - 1 : 0] ex_alu_result;
wire ex_alu_zero_flag;
wire [REG_ADDR_WIDTH - 1 : 0] ex_write_reg_addr_in;
assign ex_alu_input_b = (ex_ALUsrc) ? ex_sign_extended : ex_rt_data;
assign ex_write_reg_addr_in = (ex_RegDst) ? ex_rd_addr : ex_rt_addr;

Shift_Left_Unit #(.WIDTH(WIDTH)) shift_left (
    .in (ex_sign_extended) ,
    .out (ex_shifted_sign_extended)
) ;

Adder #(.WIDTH(WIDTH)) branch_target_adder (
    .a (ex_pc_plus4) ,
    .b (ex_shifted_sign_extended) ,
    .sum (ex_branch_target)
) ;

ALU #(.WIDTH(WIDTH)) alu (
    .a (ex_rs_data) ,
    .b (ex_alu_input_b) ,
    .OpCode (ex_ALUop) ,
    .result (ex_alu_result) ,
    .Zero_Flag (ex_alu_zero_flag) ,
    .Carry_Flag ()
);

//EX_MEM PIPELINE REGISTER:
wire [WIDTH - 1 : 0] mem_alu_result;
wire [WIDTH - 1 : 0] mem_rt_data;
wire mem_zero_flag;
wire [REG_ADDR_WIDTH - 1 : 0] mem_write_reg_addr_out;
wire mem_MemRead_out;
wire mem_MemWrite_out;
wire mem_branch_out;
wire mem_RegWrite_out;
wire mem_MemtoReg_out;

EX_MEM_Reg #(.WIDTH(WIDTH)) ex_mem(
    //inputs:
    .clk(clk),
    .rst(rst),
    .MemRead_in(ex_MemRead),
    .MemWrite_in(ex_MemWrite),
    .branch_in(ex_Branch),
    .RegWrite_in(ex_RegWrite),
    .MemtoReg_in(ex_MemtoReg),
    .zero_in(ex_alu_zero_flag),
    .write_reg_addr_in(ex_write_reg_addr_in),
    .alu_result_in(ex_alu_result),
    .rt_data_in(ex_rt_data),
    .branch_target_in(ex_branch_target),

    //outputs:
    .MemRead_out(mem_MemRead_out),
    .MemWrite_out(mem_MemWrite_out),
    .branch_out(mem_branch_out),
    .RegWrite_out(mem_RegWrite_out),
    .MemtoReg_out(mem_MemtoReg_out),
    .write_reg_addr_out(mem_write_reg_addr_out),
    .alu_result_out(mem_alu_result),
    .rt_data_out(mem_rt_data),
    .branch_target_out(mem_branch_target),
    .zero_out(mem_zero_flag)
) ;

assign mem_PCSrc = mem_branch_out & mem_zero_flag;
wire [WIDTH - 1 : 0] mem_read_data;


Data_Memory #(.WIDTH(WIDTH), .ADDR_WIDTH(8)) dmem (
    .clk(clk),
    .MemRead(mem_MemRead_out),
    .MemWrite(mem_MemWrite_out),
    .addr(mem_alu_result),
    .write_data(mem_rt_data),
    .read_data(mem_read_data)
);

//MEM_WB PIPELINE REGISTER:
wire [WIDTH - 1 : 0] wb_read_data;
wire [WIDTH - 1 : 0] wb_alu_result;
wire wb_MemtoReg_out;

MEM_WB_Reg #(.WIDTH(WIDTH)) mem_wb(
    //inputs:
    .clk(clk),
    .rst(rst),
    .MemtoReg_in(mem_MemtoReg_out),
    .RegWrite_in(mem_RegWrite_out),
    .write_reg_addr_in(mem_write_reg_addr_out),
    .read_data_in(mem_read_data),
    .alu_result_in(mem_alu_result),

    //outputs:
    .MemtoReg_out(wb_MemtoReg_out),
    .RegWrite_out(wb_RegWrite_out),
    .write_reg_addr_out(wb_write_reg_addr_out),
    .read_data_out(wb_read_data),
    .alu_result_out(wb_alu_result)
) ;

assign wb_write_data = (wb_MemtoReg_out) ? wb_read_data : wb_alu_result;





endmodule
