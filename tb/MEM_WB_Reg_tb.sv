`timescale 1ns/1ps

`include "MEM_WB_Reg.v"
module MEM_WB_Reg_tb_sv;
    localparam WIDTH = 32;
    localparam PACK  = 2*WIDTH + 2 + 3;   // 2 words + 2 control bits + 3-bit write reg

    logic clk, rst;

    // inputs
    logic             RegWrite_in, MemtoReg_in;
    logic [2:0]       write_reg_addr_in;
    logic [WIDTH-1:0] read_data_in, alu_result_in;

    // outputs
    logic             RegWrite_out, MemtoReg_out;
    logic [2:0]       write_reg_addr_out;
    logic [WIDTH-1:0] read_data_out, alu_result_out;

    logic [PACK-1:0] expected;
    int errors = 0;

    //DUT:
    MEM_WB_Reg #(.WIDTH(WIDTH)) dut (
        .clk(clk), .rst(rst),
        .RegWrite_in(RegWrite_in), .MemtoReg_in(MemtoReg_in),
        .write_reg_addr_in(write_reg_addr_in),
        .read_data_in(read_data_in), .alu_result_in(alu_result_in),
        .RegWrite_out(RegWrite_out), .MemtoReg_out(MemtoReg_out),
        .write_reg_addr_out(write_reg_addr_out),
        .read_data_out(read_data_out), .alu_result_out(alu_result_out)
    );

    // clock: period 10ns -> posedge at 5, 15, 25...
    initial clk = 0;
    always #5 clk = ~clk;

    function automatic logic [PACK-1:0] pack_in();
        return {read_data_in, alu_result_in, RegWrite_in, MemtoReg_in, write_reg_addr_in};
    endfunction
    function automatic logic [PACK-1:0] pack_out();
        return {read_data_out, alu_result_out, RegWrite_out, MemtoReg_out, write_reg_addr_out};
    endfunction

    task automatic set_inputs(input logic [PACK-1:0] v);
        {read_data_in, alu_result_in, RegWrite_in, MemtoReg_in, write_reg_addr_in} = v;
    endtask

    task automatic check(input string tag);
        if (pack_out() !== expected) begin
            $display("ERROR [%s] t=%0t: out=%h expected=%h", tag, $time, pack_out(), expected);
            errors++;
        end
    endtask

    initial begin
        $dumpfile("mem_wb_reg_waves.vcd");
        $dumpvars(0, MEM_WB_Reg_tb_sv);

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
            set_inputs({$urandom, $urandom, $urandom});
            @(posedge clk); #1;
            expected = pack_in();
            check("random");
        end

        // ---------- 4. reset in the middle of a run ----------
        rst = 1;
        @(posedge clk); #1;
        expected = '0;
        check("mid-run reset");

        if (errors == 0) $display("=== MEM_WB_Reg Tests PASSED ===");
        else             $display("=== MEM_WB_Reg Tests FAILED: %0d errors ===", errors);
        $finish;
    end
endmodule
