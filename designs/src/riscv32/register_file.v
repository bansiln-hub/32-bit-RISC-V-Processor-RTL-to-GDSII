
module register_file (
    input  wire        clk,
    input  wire        reset,

    input  wire [4:0]  read_addr1,
    input  wire [4:0]  read_addr2,
    output wire [31:0] read_data1,
    output wire [31:0] read_data2,

    input  wire        write_enable,
    input  wire [4:0]  write_addr,
    input  wire [31:0] write_data,

    input  wire [4:0]  debug_addr1,
    input  wire [4:0]  debug_addr2,
    input  wire [4:0]  debug_addr3,
    output wire [31:0] debug_data1,
    output wire [31:0] debug_data2,
    output wire [31:0] debug_data3
);

    reg [31:0] registers [0:31];

    integer i;

    // Reset registers
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 32'b0;
        end
        else if (write_enable && write_addr != 5'd0) begin
            registers[write_addr] <= write_data;
        end
    end

    assign debug_data1 = (debug_addr1 == 5'd0) ? 32'b0 : registers[debug_addr1];
    assign debug_data2 = (debug_addr2 == 5'd0) ? 32'b0 : registers[debug_addr2];
    assign debug_data3 = (debug_addr3 == 5'd0) ? 32'b0 : registers[debug_addr3];

    // Two asynchronous read ports
assign read_data1 = (read_addr1 == 5'd0) ? 32'b0 :
                    (write_enable && write_addr != 5'd0 &&
                     write_addr == read_addr1) ? write_data :
                    registers[read_addr1];

assign read_data2 = (read_addr2 == 5'd0) ? 32'b0 :
                    (write_enable && write_addr != 5'd0 &&
                     write_addr == read_addr2) ? write_data :
                    registers[read_addr2];
endmodule
