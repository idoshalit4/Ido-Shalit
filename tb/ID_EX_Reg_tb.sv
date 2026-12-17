`timescale 1ns/1ps

`include "ID_EX_Reg.v"
module ID_EX_Reg_tb_sv;
    localparam WIDTH = 32;

    logic clk, rst;

    // inputs
    logic [WIDTH-1:0] pc_plus4_in, rs_data_in, rt_data_in, sign_extended_in;
    logic             RegDst_in, ALUsrc_in, MemRead_in, MemWrite_in, branch_in, RegWrite_in, MemtoReg_in;
    logic [2:0]       ALUop_in, rs_addr_in, rt_addr_in, rd_addr_in;

    // outputs
    logic [WIDTH-1:0] pc_plus4_out, rs_data_out, rt_data_out, sign_extended_out;
    logic             RegDst_out, ALUsrc_out, MemRead_out, MemWrite_out, branch_out, RegWrite_out, MemtoReg_out;
    logic [2:0]       ALUop_out, rs_addr_out, rt_addr_out, rd_addr_out;

    int errors = 0;

    //DUT:
    ID_EX_Reg #(.WIDTH(WIDTH)) dut (
        .clk(clk), .rst(rst),
        .pc_plus4_in(pc_plus4_in),
        .RegDst_in(RegDst_in), .ALUsrc_in(ALUsrc_in), .ALUop_in(ALUop_in),
        .MemRead_in(MemRead_in), .MemWrite_in(MemWrite_in), .branch_in(branch_in),
        .RegWrite_in(RegWrite_in), .MemtoReg_in(MemtoReg_in),
        .rs_data_in(rs_data_in), .rt_data_in(rt_data_in), .sign_extended_in(sign_extended_in),
        .rs_addr_in(rs_addr_in), .rt_addr_in(rt_addr_in), .rd_addr_in(rd_addr_in),
        .pc_plus4_out(pc_plus4_out),
        .RegDst_out(RegDst_out), .ALUsrc_out(ALUsrc_out), .ALUop_out(ALUop_out),
        .MemRead_out(MemRead_out), .MemWrite_out(MemWrite_out), .branch_out(branch_out),
        .RegWrite_out(RegWrite_out), .MemtoReg_out(MemtoReg_out),
        .rs_data_out(rs_data_out), .rt_data_out(rt_data_out), .sign_extended_out(sign_extended_out),
        .rs_addr_out(rs_addr_out), .rt_addr_out(rt_addr_out), .rd_addr_out(rd_addr_out)
    );

    // clock: period 10ns -> posedge at 5, 15, 25...
    initial clk = 0;
    always #5 clk = ~clk;

    // pack every input / output into one vector so a single compare checks all 15 fields
    // (also catches a field that is too narrow: its upper bits would be lost)
    function automatic logic [4*WIDTH+8+4*3-1:0] pack_in();
        return {pc_plus4_in, rs_data_in, rt_data_in, sign_extended_in,
                RegDst_in, ALUsrc_in, MemRead_in, MemWrite_in, branch_in, RegWrite_in, MemtoReg_in, 1'b0,
                ALUop_in, rs_addr_in, rt_addr_in, rd_addr_in};
    endfunction
    function automatic logic [4*WIDTH+8+4*3-1:0] pack_out();
        return {pc_plus4_out, rs_data_out, rt_data_out, sign_extended_out,
                RegDst_out, ALUsrc_out, MemRead_out, MemWrite_out, branch_out, RegWrite_out, MemtoReg_out, 1'b0,
                ALUop_out, rs_addr_out, rt_addr_out, rd_addr_out};
    endfunction

    task automatic randomize_inputs();
        pc_plus4_in = $urandom; rs_data_in = $urandom; rt_data_in = $urandom; sign_extended_in = $urandom;
        {RegDst_in, ALUsrc_in, MemRead_in, MemWrite_in, branch_in, RegWrite_in, MemtoReg_in} = $urandom;
        ALUop_in = $urandom; rs_addr_in = $urandom; rt_addr_in = $urandom; rd_addr_in = $urandom;
    endtask

    logic [4*WIDTH+8+4*3-1:0] expected;

    task automatic check(input string tag);
        if (pack_out() !== expected) begin
            $display("ERROR [%s] t=%0t: out=%h expected=%h", tag, $time, pack_out(), expected);
            errors++;
        end
    endtask

    initial begin
        $dumpfile("id_ex_reg_waves.vcd");
        $dumpvars(0, ID_EX_Reg_tb_sv);

        // ---------- 1. reset -> every field 0 (a real bubble: all control bits off) ----------
        rst = 1;
        pc_plus4_in = '1; rs_data_in = '1; rt_data_in = '1; sign_extended_in = '1;
        {RegDst_in, ALUsrc_in, MemRead_in, MemWrite_in, branch_in, RegWrite_in, MemtoReg_in} = '1;
        ALUop_in = '1; rs_addr_in = '1; rt_addr_in = '1; rd_addr_in = '1;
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
            randomize_inputs();
            @(posedge clk); #1;
            expected = pack_in();
            check("random");
        end

        // ---------- 4. reset in the middle of a run ----------
        rst = 1;
        @(posedge clk); #1;
        expected = '0;
        check("mid-run reset");

        if (errors == 0) $display("=== ID_EX_Reg Tests PASSED ===");
        else             $display("=== ID_EX_Reg Tests FAILED: %0d errors ===", errors);
        $finish;
    end
endmodule
