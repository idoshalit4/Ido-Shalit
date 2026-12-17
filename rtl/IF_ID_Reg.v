module 
    IF_ID_Reg #(
        parameter WIDTH = 32
    )(
        input clk,
        input rst,
        input [WIDTH - 1 : 0] pc_plus4_in,
        input [WIDTH - 1 : 0] instruction_in,
        output reg [WIDTH - 1 : 0] pc_plus4_out,
        output reg [WIDTH - 1 : 0] instruction_out
    );

    always @ (posedge clk) begin
        if (rst) begin

            // reset the outputs to 0 on reset:

            pc_plus4_out <= {WIDTH{1'b0}};
            instruction_out <= {WIDTH{1'b0}};

        end

        else begin

            //otherwise, latch the inputs to the outputs on the rising edge of the clock:

            pc_plus4_out <= pc_plus4_in;
            instruction_out <= instruction_in;
            
        end
    end
endmodule
