module data_memory (
    input  wire        clk,
    input  wire        reset,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [31:0] address,
    input  wire [31:0] write_data,
    output wire [31:0] read_data
);

    reg [31:0] memory [0:255];

    integer i;

    // Reset memory and perform synchronous writes
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            for (i = 0; i < 256; i = i + 1)
                memory[i] <= 32'b0;
        end
        else if (mem_write) begin
            memory[address[9:2]] <= write_data;
        end
    end

    // Asynchronous memory read
    assign read_data = mem_read ?
                       memory[address[9:2]] : 32'b0;

endmodule
