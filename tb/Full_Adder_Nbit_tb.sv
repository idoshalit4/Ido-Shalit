`timescale 1ns/1ps

`include "Full_Adder_Nbit.v"

module Full_Adder_Nbit_tb_sv;
    localparam WIDTH = 32;

    logic [WIDTH-1:0] a;
    logic [WIDTH-1:0] b;
    logic sub;
    logic [WIDTH-1:0] sum;
    logic cout;

    //We will add another variable for software calculation of a+b, We will use it to compare with the Hardware calculation
    logic [WIDTH:0] expected_result;


    //DUT:
    Full_Adder_Nbit dut(
        .a (a),
        .b (b),
        .sub (sub),
        .sum (sum),
        .cout (cout)
);

    // stimulus block:
    initial begin

        $dumpfile("full_adder_waves.vcd");
        $dumpvars(0, Full_Adder_Nbit_tb_sv);

        // system reset:
        a = 32'b0;
        b = 32'b0;
        sub = 1'b0;
        

        $monitor ("Time = %0t | sub = %b | a = %b | b = %b |  sum = %b | cout = %b", $time , sub , a , b ,sum , cout);

        $display("=== Starting Tests For Full Adder ===");

        //Test Edge Cases 1 : Ripple Carry Propagation (0xFFFFFFFF + 1)
        $display("Testing Edge case : Ripple Carry Propagation");

        #10;
        a = 32'hFFFF_FFFF; //a = max unsigned 32-bit value
        b = 32'h0000_0001; //b = 1
        sub = 1'b0;
        //Expected Result: sum = 0000_0000_..._0000 , cout = 1

        //Case 2: Unsigned Max Overflow (0xFFFFFFFF + 0xFFFFFFFF)
        #10;
        $display ("Tesing Edge Case : Unsigned Max Overflow");
        a = 32'hFFFF_FFFF;
        b = 32'hFFFF_FFFF;
        sub = 1'b0;
        //Expected Result: sum = FFFF_FFFE , cout = 1

        //Case 3: Zero Subtraction (0xFFFFFFFF - 0xFFFFFFFF)
        #10;
        $display("Tesing Edge Case : Zero Substraction");
        a = 32'hFFFF_FFFF;
        b = 32'hFFFF_FFFF;
        sub = 1'b1;
        //Expected Result: sum = 0000_0000 , cout = 1

        //Case 4: Negative Result (0-1-> Result in Two's complement)
        #10;
        $display("Tesing Edge Case : Negative Result");
        a = 32'b0; // a=0
        b = 32'b1; // b=1
        sub = 1'b1; //sub =1
        // Expected Result: sum = 1111_1111, cout = 0 (No carry = Borrow)
        
        $display("==Starting Automated Verification==");

        //Randomized Addition Tests (sub = 0)
        $display("Starting 100 Randomized Addition Tests:");
        sub = 1'b0;
        for (int i = 0; i<100; i++) begin
            a = $urandom();
            b = $urandom();
            #10;
            // Calculate expected 9-bit result using exact 2's complement hardware logic
            expected_result = a + b;
            if (sum !== expected_result[WIDTH-1:0] || cout !== expected_result[WIDTH] ) begin
                $display("ERROR at ADD: a = %b , b = %b | Expected Sum = %b, Expected Cout = %b | Got: Sum = %b , Cout = %b ",
                a , b , expected_result[WIDTH-1:0], expected_result[WIDTH], sum , cout);
                
            end
        end

        // --- Randomized Subtraction Tests (sub = 1) ---
        $display("Starting 100 Randomized Subtraction Tests:");
        sub = 1'b1;
        for (int i = 0; i < 100; i++) begin
            a = $urandom();
            b = $urandom();
            #10;
            
            // Calculate expected 9-bit result using exact 2's complement hardware logic
            expected_result = (a-b);
            
            if ((sum !== expected_result[WIDTH-1:0]) || (cout !== ~(expected_result[WIDTH]))) begin
                $display("ERROR at SUB: a = %b, b = %b | Expected sum = %b, cout = %b | Got sum = %b, cout = %b",
                         a, b, expected_result[WIDTH-1:0], ~(expected_result[WIDTH]), sum, cout);
            end
        end
        //End Of Simulation
        #10;
        $display("=== Full_Adder_Nbit Automated Tests Completed ===");
        $finish;
        
    end
endmodule
