// Grouped_Adder_Nbit.v - sparse Kogge-Stone adder / subtractor (groups of 4 bits).
// Same ports and same behavior as Full_Adder_Nbit and Fast_Adder_Nbit.
// The prefix tree computes only the carry into every group of 4 bits; each group
// then finishes its own carries. Fewer gates and long wires than Fast_Adder_Nbit.
// WIDTH must be 4 x a power of 2, and at least 8.
//
// Unit delay for WIDTH = 32:
//   1 (g,p) + 2x2 (group G,P) + 3x2 (tree) + 2 (carries in the group) + 1 (sum) = 14
// (the b ^ sub gate adds 1, as in the other adders).

`ifndef GROUPED_ADDER_NBIT_V
`define GROUPED_ADDER_NBIT_V

module Grouped_Adder_Nbit #(
    parameter WIDTH = 32
)(
    input  [WIDTH-1:0] a, b,
    input              sub,
    output [WIDTH-1:0] sum,
    output             cout
);

    localparam GROUPS = WIDTH / 4;
    localparam LEVELS = $clog2(GROUPS);

    // (b ^ sub) for sub/add:
    wire [WIDTH-1:0] b_final = b ^ {WIDTH{sub}};

    // step 1 - generate and propagate of every bit:
    wire [WIDTH-1:0] g = a & b_final;
    wire [WIDTH-1:0] p = a ^ b_final;

    wire [GROUPS-1:0] group_g;   // this group creates a carry by itself
    wire [GROUPS-1:0] group_p;   // this group passes an incoming carry through all 4 bits
    wire [GROUPS-1:0] group_c;   // the carry into this group (result of the tree)

    // steps 2 and 4 - the logic inside each group:
    genvar k;
    generate
        for (k = 0; k < GROUPS; k = k + 1) begin : group
            wire [3:0] gb = g[4*k +: 4];
            wire [3:0] pb = p[4*k +: 4];

            // step 2 - join the 4 bits (two levels):
            wire g10 = gb[1] | (pb[1] & gb[0]);
            wire p10 = pb[1] & pb[0];
            wire g32 = gb[3] | (pb[3] & gb[2]);
            wire p32 = pb[3] & pb[2];
            wire g20 = gb[2] | (pb[2] & g10);
            wire p20 = pb[2] & p10;

            assign group_g[k] = g32 | (p32 & g10);
            assign group_p[k] = p32 & p10;

            // step 4 - when the group carry arrives, all 4 carries are one AND-OR away:
            wire [3:0] c;
            assign c[0] = group_c[k];
            assign c[1] = gb[0] | (pb[0] & group_c[k]);
            assign c[2] = g10   | (p10   & group_c[k]);
            assign c[3] = g20   | (p20   & group_c[k]);

            assign sum[4*k +: 4] = pb ^ c;
        end
    endgenerate

    // step 3 - the same prefix tree as Fast_Adder_Nbit, one position per group.
    // Position 0 is the carry-in (sub), position i is group i-1.
    wire [GROUPS-1:0] G [0:LEVELS];
    wire [GROUPS-1:0] P [0:LEVELS];

    assign G[0] = {group_g[GROUPS-2:0], sub};
    assign P[0] = {group_p[GROUPS-2:0], 1'b0};

    genvar l;
    generate
        for (l = 0; l < LEVELS; l = l + 1) begin : level
            assign G[l+1] = G[l] | (P[l] & (G[l] << (1 << l)));
            assign P[l+1] = P[l] & (P[l] << (1 << l));
        end
    endgenerate

    assign group_c = G[LEVELS];
    assign cout    = group_g[GROUPS-1] | (group_p[GROUPS-1] & group_c[GROUPS-1]);

endmodule

`endif
