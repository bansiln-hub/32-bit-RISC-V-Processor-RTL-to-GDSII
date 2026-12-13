
module alu_control (
    input  wire [1:0] alu_op,
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire [6:0] funct7,
    output reg  [3:0] alu_control
);

    localparam OP_R_TYPE = 7'b0110011;
    localparam OP_I_TYPE = 7'b0010011;

    always @(*) begin
        case (alu_op)

            // Load and Store: address calculation
            2'b00:
                alu_control = 4'b0000; // ADD

            // Branch: comparison subtraction
            2'b01:
                alu_control = 4'b0001; // SUB

            // R-type and I-type arithmetic
            2'b10: begin
                case (funct3)

                    // ADD / SUB / ADDI
                    3'b000: begin
                        if (opcode == OP_R_TYPE &&
                            funct7 == 7'b0100000)
                            alu_control = 4'b0001; // SUB
                        else
                            alu_control = 4'b0000; // ADD
                    end

                    // SLL / SLLI
                    3'b001:
                        alu_control = 4'b0101;

                    // SLT / SLTI
                    3'b010:
                        alu_control = 4'b1000;

                    // SLTU / SLTIU
                    3'b011:
                        alu_control = 4'b1001;

                    // XOR / XORI
                    3'b100:
                        alu_control = 4'b0100;

                    // SRL / SRA / SRLI / SRAI
                    3'b101: begin
                        if (funct7[5])
                            alu_control = 4'b0111; // SRA
                        else
                            alu_control = 4'b0110; // SRL
                    end

                    // OR / ORI
                    3'b110:
                        alu_control = 4'b0011;

                    // AND / ANDI
                    3'b111:
                        alu_control = 4'b0010;

                    default:
                        alu_control = 4'b0000;

                endcase
            end

            default:
                alu_control = 4'b0000;

        endcase
    end

endmodule
