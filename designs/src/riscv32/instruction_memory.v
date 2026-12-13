
module instruction_memory (
    input  wire [31:0] address,
    output wire [31:0] instruction
);

    reg [31:0] memory [0:255];

    // Instruction memory read
    assign instruction = memory[address[9:2]];

    // Load program instructions from a hex file
    initial begin
        $readmemh("programs/program.hex", memory);
    end

endmodule
