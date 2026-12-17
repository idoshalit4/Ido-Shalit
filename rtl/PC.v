module PC #(
    parameter WIDTH = 32
)

(
    input clk,
    input rst,
    input [WIDTH - 1:0] pc_next,
    output reg [WIDTH - 1:0] pc
);

    always@(posedge clk) begin
        if(rst) begin
            pc <= {WIDTH{1'b0}};
        end
        else begin
            pc <= pc_next;
        end
    end

endmodule
