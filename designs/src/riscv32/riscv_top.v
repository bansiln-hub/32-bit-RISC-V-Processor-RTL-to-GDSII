module riscv_top (
    input wire clk,
    input wire reset,
    output wire [31:0] debug_pc,
    output wire [31:0] debug_reg1,
    output wire [31:0] debug_reg2,
    output wire [31:0] debug_reg3
);

    // ==========================================
    // 1. INSTRUCTION FETCH (IF)
    // ==========================================

    wire [31:0] debug_data1, debug_data2, debug_data3;
    assign debug_reg1 = debug_data1;
    assign debug_reg2 = debug_data2;
    assign debug_reg3 = debug_data3;

    wire [31:0] pc_current;
    wire [31:0] pc_next;
    wire [31:0] instruction_fetch;

    assign debug_pc = pc_current;

wire pc_write;
wire if_id_write;
wire id_ex_flush;

wire jump_taken;
wire branch_taken;
wire branch_condition;
wire [31:0] jump_target;
wire pc_enable_final;

    program_counter pc_reg (
        .clk(clk),
        .reset(reset),
        .pc_enable(pc_enable_final),
        .next_pc(pc_next),
        .pc(pc_current)
    );

    instruction_memory instr_mem (
        .address(pc_current),
        .instruction(instruction_fetch)
    );

    // ==========================================
    // 2. IF / ID PIPELINE REGISTER
    // ==========================================

    wire [31:0] if_id_pc;
    wire [31:0] if_id_pc4;
    wire [31:0] if_id_instruction;

    if_id if_id_reg (
        .clk(clk),
        .reset(reset),
        .enable(if_id_write),
        .flush(jump_taken || branch_taken),
        .pc_in(pc_current),
        .pc_plus4_in(pc_next),
        .instruction_in(instruction_fetch),
        .pc_out(if_id_pc),
        .pc_plus4_out(if_id_pc4),
        .instruction_out(if_id_instruction)
    );

    // ==========================================
    // 3. INSTRUCTION DECODE (ID)
    // ==========================================

    wire [6:0] opcode;
    wire [4:0] rs1;
    wire [4:0] rs2;
wire [6:0] id_ex_opcode;
    wire [4:0] rd;
    wire [2:0] funct3;
    wire [6:0] funct7;

    assign opcode = if_id_instruction[6:0];
    assign rd     = if_id_instruction[11:7];
    assign funct3 = if_id_instruction[14:12];
    assign rs1    = if_id_instruction[19:15];
    assign rs2    = if_id_instruction[24:20];
    assign funct7 = if_id_instruction[31:25];

    wire [31:0] read_data1;
    wire [31:0] read_data2;

    wire wb_reg_write;
    wire [4:0] wb_rd;
    wire [31:0] wb_data;

    register_file reg_file (
        .clk(clk),
        .reset(reset),
        .read_addr1(rs1),
        .read_addr2(rs2),
        .read_data1(read_data1),
        .read_data2(read_data2),
        .write_enable(wb_reg_write),
        .write_addr(wb_rd),
        .write_data(wb_data),
        .debug_addr1(5'd1),
        .debug_addr2(5'd2),
        .debug_addr3(5'd3),
        .debug_data1(debug_data1),
        .debug_data2(debug_data2),
        .debug_data3(debug_data3)
    );

    wire reg_write_decode;
    wire alu_src_decode;
    wire mem_read_decode;
    wire mem_write_decode;
    wire mem_to_reg_decode;
    wire branch_decode;
    wire jump_decode;
    wire [1:0] alu_op_decode;

    control_unit control (
        .opcode(opcode),
        .reg_write(reg_write_decode),
        .alu_src(alu_src_decode),
        .mem_read(mem_read_decode),
        .mem_write(mem_write_decode),
        .mem_to_reg(mem_to_reg_decode),
        .branch(branch_decode),
        .jump(jump_decode),
        .alu_op(alu_op_decode)
    );

    // Immediate format selection
    reg [2:0] imm_type;
    wire [31:0] immediate_decode;

    always @(*) begin
        case (opcode)
            7'b0100011: imm_type = 3'b001; // S-type
            7'b1100011: imm_type = 3'b010; // B-type
            7'b0110111,
            7'b0010111: imm_type = 3'b011; // U-type
            7'b1101111: imm_type = 3'b100; // J-type
            default:    imm_type = 3'b000; // I-type
        endcase
    end

    imm_gen immediate_generator (
        .instruction(if_id_instruction),
        .imm_type(imm_type),
        .immediate(immediate_decode)
    );

    wire [3:0] alu_control_decode;

    alu_control alu_control_unit (
        .alu_op(alu_op_decode),
        .opcode(opcode),
        .funct3(funct3),
        .funct7(funct7),
        .alu_control(alu_control_decode)
    );

    // ==========================================
    // 4. HAZARD DETECTION
    // ==========================================

    wire id_ex_mem_read;
wire [4:0] id_ex_rd;
    hazard_detection hazard_unit (
        .id_ex_rd(id_ex_rd),
        .id_ex_mem_read(id_ex_mem_read),
        .if_id_opcode(opcode),
        .if_id_rs1(rs1),
        .if_id_rs2(rs2),
        .pc_write(pc_write),
        .if_id_write(if_id_write),
        .id_ex_flush(id_ex_flush)
    );

    // ==========================================
    // 5. ID / EX PIPELINE REGISTER
    // ==========================================

    wire [31:0] id_ex_pc;
    wire [31:0] id_ex_pc4;
    wire [31:0] id_ex_data1;
    wire [31:0] id_ex_data2;
    wire [31:0] id_ex_immediate;

    wire [4:0] id_ex_rs1;
    wire [4:0] id_ex_rs2;

    wire [2:0] id_ex_funct3;
    wire [6:0] id_ex_funct7;

    wire id_ex_reg_write;
    wire id_ex_mem_write;
    wire id_ex_mem_to_reg;
    wire id_ex_branch;
    wire id_ex_jump;
    wire id_ex_alu_src;
    wire [3:0] id_ex_alu_control;

    id_ex id_ex_reg (
        .clk(clk),
        .reset(reset),
        .enable(1'b1),
        .flush(id_ex_flush || jump_taken || branch_taken),

        .pc_in(if_id_pc),
        .pc_plus4_in(if_id_pc4),
        .read_data1_in(read_data1),
        .read_data2_in(read_data2),
        .immediate_in(immediate_decode),

.opcode_in(opcode),
        .rs1_in(rs1),
        .rs2_in(rs2),
        .rd_in(rd),
        .funct3_in(funct3),
        .funct7_in(funct7),

        .reg_write_in(reg_write_decode),
        .mem_read_in(mem_read_decode),
        .mem_write_in(mem_write_decode),
        .mem_to_reg_in(mem_to_reg_decode),
        .branch_in(branch_decode),
        .jump_in(jump_decode),
        .alu_src_in(alu_src_decode),
        .alu_control_in(alu_control_decode),

        .pc_out(id_ex_pc),
        .pc_plus4_out(id_ex_pc4),
        .read_data1_out(id_ex_data1),
        .read_data2_out(id_ex_data2),
        .immediate_out(id_ex_immediate),

.opcode_out(id_ex_opcode),
        .rs1_out(id_ex_rs1),
        .rs2_out(id_ex_rs2),
        .rd_out(id_ex_rd),
        .funct3_out(id_ex_funct3),
        .funct7_out(id_ex_funct7),

        .reg_write_out(id_ex_reg_write),
        .mem_read_out(id_ex_mem_read),
        .mem_write_out(id_ex_mem_write),
        .mem_to_reg_out(id_ex_mem_to_reg),
        .branch_out(id_ex_branch),
        .jump_out(id_ex_jump),
        .alu_src_out(id_ex_alu_src),
        .alu_control_out(id_ex_alu_control)
    );

    // ==========================================
    // 6. FORWARDING UNIT
    // ==========================================

    wire [1:0] forward_a;
    wire [1:0] forward_b;

    wire [31:0] ex_mem_alu_result;
    wire [31:0] ex_mem_pc4;
    wire [31:0] mem_wb_memory_data;
wire [31:0] mem_wb_alu_result;
    wire mem_wb_mem_to_reg;
    wire mem_wb_link;

    wire ex_mem_reg_write;
    wire [4:0] ex_mem_rd;
    wire ex_mem_mem_read;
    wire ex_mem_link;

    forwarding_unit forwarding (
        .id_ex_rs1(id_ex_rs1),
        .id_ex_rs2(id_ex_rs2),

        // Do not forward a load's address as its loaded data.
        .ex_mem_rd(ex_mem_rd),
        .ex_mem_reg_write(ex_mem_reg_write && !ex_mem_mem_read),

        .mem_wb_rd(wb_rd),
        .mem_wb_reg_write(wb_reg_write),

        .forward_a(forward_a),
        .forward_b(forward_b)
    );

    reg [31:0] forwarded_a;
    reg [31:0] forwarded_b;

    always @(*) begin

        case (forward_a)
            2'b10: forwarded_a = ex_mem_link ? ex_mem_pc4 : ex_mem_alu_result;
            2'b01: forwarded_a = wb_data;
            default: forwarded_a = id_ex_data1;
        endcase

        case (forward_b)
            2'b10: forwarded_b = ex_mem_link ? ex_mem_pc4 : ex_mem_alu_result;
            2'b01: forwarded_b = wb_data;
            default: forwarded_b = id_ex_data2;
        endcase

    end

    // ==========================================
    // 7. EXECUTE (EX)
    // ==========================================

    wire [31:0] alu_operand_b;
    wire [31:0] alu_result;
    wire alu_zero;

    assign alu_operand_b =
        id_ex_alu_src ? id_ex_immediate : forwarded_b;

    alu alu_unit (
        .operand_a(forwarded_a),
        .operand_b(alu_operand_b),
        .alu_control(id_ex_alu_control),
        .alu_result(alu_result),
        .zero(alu_zero)
    );

    // ==========================================
    // 8. EX / MEM PIPELINE REGISTER
    // ==========================================

    wire [31:0] ex_mem_write_data;

    wire ex_mem_mem_write;
    wire ex_mem_mem_to_reg;

    ex_mem ex_mem_reg (
        .clk(clk),
        .reset(reset),
        .flush(1'b0),

        .alu_result_in(alu_result),
        .write_data_in(forwarded_b),
        .pc_plus4_in(id_ex_pc4),

        .rd_in(id_ex_rd),

        .reg_write_in(id_ex_reg_write),
        .mem_read_in(id_ex_mem_read),
        .mem_write_in(id_ex_mem_write),
        .mem_to_reg_in(id_ex_mem_to_reg),
        .link_in(id_ex_jump),

        .alu_result_out(ex_mem_alu_result),
        .write_data_out(ex_mem_write_data),
        .pc_plus4_out(ex_mem_pc4),

        .rd_out(ex_mem_rd),

        .reg_write_out(ex_mem_reg_write),
        .mem_read_out(ex_mem_mem_read),
        .mem_write_out(ex_mem_mem_write),
        .mem_to_reg_out(ex_mem_mem_to_reg),
        .link_out(ex_mem_link)
    );

    // ==========================================
    // 9. MEMORY ACCESS (MEM)
    // ==========================================

    wire [31:0] memory_read_data;

    data_memory data_mem (
        .clk(clk),
        .reset(reset),
        .mem_read(ex_mem_mem_read),
        .mem_write(ex_mem_mem_write),
        .address(ex_mem_alu_result),
        .write_data(ex_mem_write_data),
        .read_data(memory_read_data)
    );

    // ==========================================
    // 10. MEM / WB PIPELINE REGISTER
    // ==========================================

    wire [31:0] mem_wb_pc4;
    wire mem_wb_reg_write;

    mem_wb mem_wb_reg (
        .clk(clk),
        .reset(reset),
        .flush(1'b0),

        .memory_data_in(memory_read_data),
        .alu_result_in(ex_mem_alu_result),
        .pc_plus4_in(ex_mem_pc4),

        .rd_in(ex_mem_rd),

        .reg_write_in(ex_mem_reg_write),
        .mem_to_reg_in(ex_mem_mem_to_reg),
        .link_in(ex_mem_link),

        .memory_data_out(mem_wb_memory_data),
        .alu_result_out(mem_wb_alu_result),
        .pc_plus4_out(mem_wb_pc4),

        .rd_out(wb_rd),

        .reg_write_out(wb_reg_write),
        .mem_to_reg_out(mem_wb_mem_to_reg),
        .link_out(mem_wb_link)
    );

    // ==========================================
    // 11. WRITE BACK (WB)
    // ==========================================

    assign wb_data = mem_wb_link ? mem_wb_pc4 :
                     mem_wb_mem_to_reg ? mem_wb_memory_data :
                     mem_wb_alu_result;
assign branch_condition =
    (id_ex_funct3 == 3'b000) ? (forwarded_a == forwarded_b) :
    (id_ex_funct3 == 3'b001) ? (forwarded_a != forwarded_b) :
    (id_ex_funct3 == 3'b100) ? ($signed(forwarded_a) < $signed(forwarded_b)) :
    (id_ex_funct3 == 3'b101) ? ($signed(forwarded_a) >= $signed(forwarded_b)) :
    (id_ex_funct3 == 3'b110) ? (forwarded_a < forwarded_b) :
    (id_ex_funct3 == 3'b111) ? (forwarded_a >= forwarded_b) :
    1'b0;

assign branch_taken = id_ex_branch && branch_condition;
assign jump_taken = id_ex_jump;

assign jump_target =
    (id_ex_opcode == 7'b1100111) ?
    ((forwarded_a + id_ex_immediate) & 32'hFFFFFFFE) :
    (id_ex_pc + id_ex_immediate);

assign pc_next = (jump_taken || branch_taken) ?
                 jump_target : (pc_current + 32'd4);

assign pc_enable_final = pc_write || jump_taken || branch_taken;

endmodule
