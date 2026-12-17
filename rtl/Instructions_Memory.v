module Instructions_Memory #(
    parameter WIDTH = 32,
    parameter ADDR_WIDTH = 8 ,// 8 bits -> 256 words of 32 bits
    parameter MEM_FILE   = "instructions.hex" 
)(
    
    input [WIDTH - 1:0] addr, // address of the instruction to fetch
    output [WIDTH - 1:0] instruction // fetched instruction
) ;

    reg[WIDTH - 1:0] memory [0:( 1 << ADDR_WIDTH) - 1]; // instruction memory

   // load the program once, before the simulation starts
    integer i;
    initial begin

        for (i = 0; i < (1<<ADDR_WIDTH); i = i + 1) begin

            memory[i] = {WIDTH{1'b0}};   // clear everything first (no X in unused words)

        end

        $readmemh(MEM_FILE, memory);     // then overwrite the first words with the program
    
    end


    assign instruction = memory[addr[ADDR_WIDTH + 1:2]]; // // drop the 2 low bits (= divide by 4) and keep ADDR_WIDTH bits as the word index.

endmodule