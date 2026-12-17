`timescale 1ns/1ps

`include "Hazard_Detection_Unit.v"

// Exhaustive test: every combination of the 12 input bits (4096 cases),
// compared against a reference model (lecture 11, slides 12-16 and 26).
module Hazard_Detection_Unit_tb_sv;
    logic [2:0] id_rs_addr, id_rt_addr, ex_rt_addr;
    logic       id_MemRead, ex_MemRead, PCSrc;
    logic       PCWrite, IF_IDWrite, IF_Flush, Bubble, EX_Flush;
    int errors = 0;

    Hazard_Detection_Unit dut (
        .id_rs_addr(id_rs_addr), .id_rt_addr(id_rt_addr), .id_MemRead(id_MemRead),
        .ex_rt_addr(ex_rt_addr), .ex_MemRead(ex_MemRead), .PCSrc(PCSrc),
        .PCWrite(PCWrite), .IF_IDWrite(IF_IDWrite), .IF_Flush(IF_Flush),
        .Bubble(Bubble), .EX_Flush(EX_Flush)
    );

    function automatic logic [4:0] ref_out();
        logic reads_rt, stall;
        reads_rt = !id_MemRead;                       // a lw in ID writes its Rt, does not read it
        stall = ex_MemRead && (ex_rt_addr == id_rs_addr || (reads_rt && ex_rt_addr == id_rt_addr));
        //        PCWrite          IF_IDWrite       IF_Flush Bubble          EX_Flush
        return {(!stall || PCSrc), (!stall || PCSrc), PCSrc, (stall || PCSrc), PCSrc};
    endfunction

    task automatic check(input string tag, input logic [4:0] exp);
        if ({PCWrite, IF_IDWrite, IF_Flush, Bubble, EX_Flush} !== exp) begin
            $display("ERROR [%s]: got %b expected %b (PCWrite IF_IDWrite IF_Flush Bubble EX_Flush)",
                     tag, {PCWrite, IF_IDWrite, IF_Flush, Bubble, EX_Flush}, exp);
            errors++;
        end
    endtask

    initial begin
        $display("== Starting Tests For Hazard_Detection_Unit ==");

        // ---------- 1. directed cases ----------
        // lw R1 in EX, add using R1 in ID -> stall
        ex_MemRead = 1; ex_rt_addr = 1; id_MemRead = 0; id_rs_addr = 1; id_rt_addr = 2; PCSrc = 0;
        #1; check("load-use stall", 5'b00010);
        // lw R1 in EX, lw R1 in ID (writes R1, does not read it) -> no stall
        id_MemRead = 1; id_rs_addr = 3; id_rt_addr = 1;
        #1; check("lw after lw, same dest", 5'b11000);
        // the same, but the lw in ID uses R1 as its base -> stall
        id_rs_addr = 1;
        #1; check("lw base hazard", 5'b00010);
        // taken branch at the same time as a stall -> the branch wins
        PCSrc = 1;
        #1; check("stall + taken branch", 5'b11111);
        // no lw in EX -> nothing
        ex_MemRead = 0; PCSrc = 0;
        #1; check("no hazard", 5'b11000);

        // ---------- 2. exhaustive ----------
        for (int v = 0; v < (1 << 12); v++) begin
            {id_rs_addr, id_rt_addr, id_MemRead, ex_rt_addr, ex_MemRead, PCSrc} = v[11:0];
            #1;
            check("exhaustive", ref_out());
        end

        if (errors == 0) $display("=== Hazard_Detection_Unit Tests PASSED ===");
        else             $display("=== Hazard_Detection_Unit Tests FAILED: %0d errors ===", errors);
        $finish;
    end
endmodule
