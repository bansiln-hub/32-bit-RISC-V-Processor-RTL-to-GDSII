
module program_counter (
    input  wire        clk,
    input  wire        reset,
    input  wire        pc_enable,
    input  wire [31:0] next_pc,
    output reg  [31:0] pc
);

    always @(posedge clk or posedge reset) begin
        if (reset)
            pc <= 32'h00000000;
        else if (pc_enable)
            pc <= next_pc;
    end

endmodule

