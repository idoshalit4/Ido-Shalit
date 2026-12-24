`timescale 1ns/1ps

`include "Grouped_Adder_Nbit.v"
`include "Full_Adder_Nbit.v"

// Checks Grouped_Adder_Nbit against plain arithmetic and against the ripple adder:
//   WIDTH = 8  : every possible input (2^17 cases)
//   WIDTH = 32 : a walking carry chain, corner values and random values
module Grouped_Adder_Nbit_tb;

    int errors = 0;
    int checks = 0;

    // 8-bit DUT:
    logic [7:0] a8, b8;
    logic       sub8;
    wire  [7:0] sum8;
    wire        cout8;
    logic [8:0] exp8;

    Grouped_Adder_Nbit #(.WIDTH(8)) dut8 (.a(a8), .b(b8), .sub(sub8), .sum(sum8), .cout(cout8));

    // 32-bit DUT and the ripple adder it should replace:
    logic [31:0] a, b;
    logic        sub;
    wire  [31:0] sum, ripple_sum;
    wire         cout, ripple_cout;
    logic [32:0] expected;

    Grouped_Adder_Nbit #(.WIDTH(32)) dut32  (.a(a), .b(b), .sub(sub), .sum(sum), .cout(cout));
    Full_Adder_Nbit #(.WIDTH(32)) ripple (.a(a), .b(b), .sub(sub), .sum(ripple_sum), .cout(ripple_cout));

    task check32(input logic [31:0] ta, input logic [31:0] tb, input logic tsub);
        a = ta; b = tb; sub = tsub;
        #1;
        expected = {1'b0, a} + {1'b0, (sub ? ~b : b)} + {32'b0, sub};
        checks++;
        if ({cout, sum} !== expected || {cout, sum} !== {ripple_cout, ripple_sum}) begin
            errors++;
            if (errors <= 10)
                $display("ERROR: a=%h b=%h sub=%b | expected %h | grouped %h | ripple %h",
                         a, b, sub, expected, {cout, sum}, {ripple_cout, ripple_sum});
        end
    endtask

    logic [31:0] corner [0:5];

    initial begin
        // exhaustive, 8 bits:
        for (int n = 0; n < (1 << 17); n++) begin
            {sub8, a8, b8} = n[16:0];
            #1;
            exp8 = {1'b0, a8} + {1'b0, (sub8 ? ~b8 : b8)} + {8'b0, sub8};
            checks++;
            if ({cout8, sum8} !== exp8) begin
                errors++;
                if (errors <= 10)
                    $display("ERROR: a=%h b=%h sub=%b | expected %h | got %h", a8, b8, sub8, exp8, {cout8, sum8});
            end
        end

        // a carry born at bit i that travels to the top, and equal operands (the beq case):
        for (int i = 0; i < 32; i++) begin
            check32(32'hFFFF_FFFF << i, 32'd1 << i, 1'b0);
            check32(32'd1 << i, 32'd1 << i, 1'b1);
            check32(32'd0, 32'd1 << i, 1'b1);
        end

        // corner values:
        corner[0] = 32'h0000_0000; corner[1] = 32'h0000_0001; corner[2] = 32'h7FFF_FFFF;
        corner[3] = 32'h8000_0000; corner[4] = 32'hFFFF_FFFF; corner[5] = 32'hAAAA_AAAA;
        for (int i = 0; i < 6; i++)
            for (int j = 0; j < 6; j++) begin
                check32(corner[i], corner[j], 1'b0);
                check32(corner[i], corner[j], 1'b1);
            end

        // random:
        for (int i = 0; i < 100000; i++)
            check32($urandom(), $urandom(), i[0]);

        if (errors == 0) $display("PASS: Grouped_Adder_Nbit, %0d checks", checks);
        else             $display("FAIL: Grouped_Adder_Nbit, %0d errors in %0d checks", errors, checks);
        $finish;
    end
endmodule
