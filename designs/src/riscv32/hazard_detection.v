
module hazard_detection (
    input  wire [4:0] id_ex_rd,
    input  wire       id_ex_mem_read,

    input  wire [6:0] if_id_opcode,
    input  wire [4:0] if_id_rs1,
    input  wire [4:0] if_id_rs2,

    output reg        pc_write,
    output reg        if_id_write,
    output reg        id_ex_flush
);

    reg uses_rs1;
    reg uses_rs2;

    always @(*) begin

        // Identify source registers used by the current instruction
        uses_rs1 = 1'b0;
        uses_rs2 = 1'b0;

        case (if_id_opcode)

            // R-type: ADD, SUB, AND, OR, etc.
            7'b0110011: begin
                uses_rs1 = 1'b1;
                uses_rs2 = 1'b1;
            end

            // I-type arithmetic
            7'b0010011: begin
                uses_rs1 = 1'b1;
            end

            // Load instructions
            7'b0000011: begin
                uses_rs1 = 1'b1;
            end

            // Store instructions
            7'b0100011: begin
                uses_rs1 = 1'b1;
                uses_rs2 = 1'b1;
            end

            // Branch instructions
            7'b1100011: begin
                uses_rs1 = 1'b1;
                uses_rs2 = 1'b1;
            end

            // JALR
            7'b1100111: begin
                uses_rs1 = 1'b1;
            end

            default: begin
                uses_rs1 = 1'b0;
                uses_rs2 = 1'b0;
            end

        endcase
    end

    always @(*) begin

        // Normal pipeline operation
        pc_write    = 1'b1;
        if_id_write = 1'b1;
        id_ex_flush = 1'b0;

        // Load-use hazard detection
        if (id_ex_mem_read &&
            (id_ex_rd != 5'd0) &&
            ((uses_rs1 && (id_ex_rd == if_id_rs1)) ||
             (uses_rs2 && (id_ex_rd == if_id_rs2)))) begin

            pc_write    = 1'b0;
            if_id_write = 1'b0;
            id_ex_flush = 1'b1;

        end
    end

endmodule
