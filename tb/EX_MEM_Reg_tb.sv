`timescale 1ns/1ps

`include "EX_MEM_Reg.v"
module EX_MEM_Reg_tb_sv;
    localparam WIDTH = 32;
    localparam PACK  = 3*WIDTH + 6 + 3;   // 3 words + 6 single bits + 3-bit write reg

    logic clk, rst;

    // inputs
    logic             MemRead_in, MemWrite_in, branch_in, RegWrite_in, MemtoReg_in, zero_in;
    logic [2:0]       write_reg_addr_in;
    logic [WIDTH-1:0] alu_result_in, rt_data_in, branch_target_in;

    // outputs
    logic             MemRead_out, MemWrite_out, branch_out, RegWrite_out, MemtoReg_out, zero_out;
    logic [2:0]       write_reg_addr_out;
    logic [WIDTH-1:0] alu_result_out, rt_data_out, branch_target_out;

    logic [PACK-1:0] expected;
    int errors = 0;

    //DUT:
    EX_MEM_Reg #(.WIDTH(WIDTH)) dut (
        .clk(clk), .rst(rst),
        .MemRead_in(MemRead_in), .MemWrite_in(MemWrite_in), .branch_in(branch_in),
        .RegWrite_in(RegWrite_in), .MemtoReg_in(MemtoReg_in), .zero_in(zero_in),
        .write_reg_addr_in(write_reg_addr_in),
        .alu_result_in(alu_result_in), .rt_data_in(rt_data_in), .branch_target_in(branch_target_in),
        .MemRead_out(MemRead_out), .MemWrite_out(MemWrite_out), .branch_out(branch_out),
        .RegWrite_out(RegWrite_out), .MemtoReg_out(MemtoReg_out), .zero_out(zero_out),
        .write_reg_addr_out(write_reg_addr_out),
        .alu_result_out(alu_result_out), .rt_data_out(rt_data_out), .branch_target_out(branch_target_out)
    );

    // clock: period 10ns -> posedge at 5, 15, 25...
    initial clk = 0;
    always #5 clk = ~clk;

    // pack all fields into one vector so a single compare checks everything
    function automatic logic [PACK-1:0] pack_in();
        return {alu_result_in, rt_data_in, branch_target_in,
                MemRead_in, MemWrite_in, branch_in, RegWrite_in, MemtoReg_in, zero_in,
                write_reg_addr_in};
    endfunction
    function automatic logic [PACK-1:0] pack_out();
        return {alu_result_out, rt_data_out, branch_target_out,
                MemRead_out, MemWrite_out, branch_out, RegWrite_out, MemtoReg_out, zero_out,
                write_reg_addr_out};
    endfunction

    task automatic set_inputs(input logic [PACK-1:0] v);
        {alu_result_in, rt_data_in, branch_target_in,
         MemRead_in, MemWrite_in, branch_in, RegWrite_in, MemtoReg_in, zero_in,
         write_reg_addr_in} = v;
    endtask

    task automatic check(input string tag);
        if (pack_out() !== expected) begin
            $display("ERROR [%s] t=%0t: out=%h expected=%h", tag, $time, pack_out(), expected);
            errors++;
        end
    endtask

    initial begin
        $dumpfile("ex_mem_reg_waves.vcd");
        $dumpvars(0, EX_MEM_Reg_tb_sv);

        // ---------- 1. reset -> every field 0 (reset wins over all-ones inputs) ----------
        rst = 1; set_inputs('1);
        @(posedge clk); #1;
        expected = '0;
        check("reset");

        // ---------- 2. all-ones passes through (every bit of every field is wired) ----------
        rst = 0;
        #2; check("hold before edge");
        @(posedge clk); #1;
        expected = pack_in();
        check("all ones");

        // ---------- 3. 500 random cycles ----------
        for (int k = 0; k < 500; k++) begin
            set_inputs({$urandom, $urandom, $urandom, $urandom});
            @(posedge clk); #1;
            expected = pack_in();
            check("random");
        end

        // ---------- 4. reset in the middle of a run ----------
        rst = 1;
        @(posedge clk); #1;
        expected = '0;
        check("mid-run reset");

        if (errors == 0) $display("=== EX_MEM_Reg Tests PASSED ===");
        else             $display("=== EX_MEM_Reg Tests FAILED: %0d errors ===", errors);
        $finish;
    end
endmodule
