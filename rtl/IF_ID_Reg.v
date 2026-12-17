module 
    IF_ID_Reg #(
        parameter WIDTH = 32
    )(
        input clk,
        input rst,
        input IF_IDWrite,              // 0 = hold the current instruction (stall)
        input IF_Flush,                // 1 = replace the instruction with a nop (taken branch)
        input [WIDTH - 1 : 0] pc_plus4_in,
        input [WIDTH - 1 : 0] instruction_in,
        output reg [WIDTH - 1 : 0] pc_plus4_out,
        output reg [WIDTH - 1 : 0] instruction_out
    );

    always @ (posedge clk) begin
        if (rst || IF_Flush) begin

            // reset or flush: clear the outputs (all-zero instruction = nop)

            pc_plus4_out <= {WIDTH{1'b0}};
            instruction_out <= {WIDTH{1'b0}};

        end

        else if (IF_IDWrite) begin

            //otherwise, latch the inputs to the outputs on the rising edge of the clock:

            pc_plus4_out <= pc_plus4_in;
            instruction_out <= instruction_in;
            
        end
    end
endmodule
