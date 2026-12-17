module PC #(
    parameter WIDTH = 32
)

(
    input clk,
    input rst,
    input PCWrite,                 // 0 = hold the current PC (stall)
    input [WIDTH - 1:0] pc_next,
    output reg [WIDTH - 1:0] pc
);

    always@(posedge clk) begin
        if(rst) begin
            pc <= {WIDTH{1'b0}};
        end
        else if (PCWrite) begin
            pc <= pc_next;
        end
    end

endmodule
