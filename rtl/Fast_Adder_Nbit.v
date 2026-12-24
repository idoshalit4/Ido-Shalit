// Fast_Adder_Nbit.v - parallel-prefix (Kogge-Stone) adder / subtractor.
// Same ports and same behavior as Full_Adder_Nbit, but the carries are computed in
// log2(WIDTH) levels instead of rippling through WIDTH full adders.
// WIDTH must be a power of 2.
//
// Unit delay for WIDTH = 32: 1 (g,p) + 5 levels x 2 + 1 (sum) = 12, versus 63 for the ripple chain
// (the b ^ sub gate adds 1 to both).

`ifndef FAST_ADDER_NBIT_V
`define FAST_ADDER_NBIT_V

module Fast_Adder_Nbit #(
    parameter WIDTH = 32
)(
    input  [WIDTH-1:0] a, b,
    input              sub,
    output [WIDTH-1:0] sum,
    output             cout
);

    localparam LEVELS = $clog2(WIDTH);

    // (b ^ sub) for sub/add, exactly as in Full_Adder_Nbit:
    wire [WIDTH-1:0] b_final = b ^ {WIDTH{sub}};

    // step 1 - what each bit does with a carry:
    wire [WIDTH-1:0] g = a & b_final;   // generate : creates a carry by itself
    wire [WIDTH-1:0] p = a ^ b_final;   // propagate: passes an incoming carry on

    // step 2 - prefix tree.
    // Position 0 is the carry-in (sub), position i is bit i-1.
    // G[l][i], P[l][i] describe a group of up to 2^l positions that ends at position i.
    wire [WIDTH-1:0] G [0:LEVELS];
    wire [WIDTH-1:0] P [0:LEVELS];

    assign G[0] = {g[WIDTH-2:0], sub};
    assign P[0] = {p[WIDTH-2:0], 1'b0};

    genvar l;
    generate
        for (l = 0; l < LEVELS; l = l + 1) begin : level
            // Join every group with the group 2^l positions below it (one AND-OR per bit).
            // Positions below 2^l get zeros from the shift: they already reach the
            // carry-in, so their G stays as it is and their P is no longer needed.
            assign G[l+1] = G[l] | (P[l] & (G[l] << (1 << l)));
            assign P[l+1] = P[l] & (P[l] << (1 << l));
        end
    endgenerate

    // step 3 - after the last level, G[LEVELS][i] is the real carry into bit i:
    wire [WIDTH-1:0] c = G[LEVELS];

    assign sum  = p ^ c;
    assign cout = g[WIDTH-1] | (p[WIDTH-1] & c[WIDTH-1]);

endmodule

`endif
