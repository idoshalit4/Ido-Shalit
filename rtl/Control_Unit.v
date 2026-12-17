module Control_Unit(
    input [1:0] opcode,
    input [2:0] funct,
    output reg RegDst,
    output reg ALUsrc,
    output reg MemtoReg,
    output reg RegWrite,
    output reg MemRead,
    output reg MemWrite,
    output reg Branch,
    output reg [2:0] ALUop
);
    
    always @(*) begin
        
        case(opcode)
        2'b00: begin // R-type instructions
            RegDst = 1;
            ALUsrc = 0;
            MemtoReg = 0;
            RegWrite = 1;
            MemRead = 0;
            MemWrite = 0;
            Branch = 0;
            ALUop = funct; // ALU operation determined by funct field
        end

        2'b01: begin // I-type instructions - lw
            RegDst = 0;
            ALUsrc = 1;
            MemtoReg = 1;
            RegWrite = 1;
            MemRead = 1;
            MemWrite = 0;
            Branch = 0;
            ALUop = 3'b000; // ALU performs addition for address calculation
        end

          2'b10: begin // I-type instructions - sw
             RegDst = 0;
            ALUsrc = 1;
            MemtoReg = 0;
            RegWrite = 0;
            MemRead = 0;
            MemWrite = 1;
            Branch = 0;
            ALUop = 3'b000; // ALU performs addition for address calculation
        end

        2'b11: begin // I-type instructions - branch
             RegDst = 0;
            ALUsrc = 0;
            MemtoReg = 0;
            RegWrite = 0;
            MemRead = 0;
            MemWrite = 0;
            Branch = 1;
            ALUop = 3'b001; // ALU performs subtraction for an equality test
        end
    endcase

    end
        
    



endmodule
