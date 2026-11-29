
module datapath (
    input logic clk,
    input logic reset,

    input logic ir_write,
    input logic a_write,
    input logic b_write,
    input logic aluout_write,
    input logic mdr_write,

    input logic pc_write,
    input logic pc_cond_write,
    input logic [1:0] pc_source,

    input logic [1:0] alu_src_a,
    input logic [1:0] alu_src_b,
    input logic [3:0] alu_ctrl,

    input logic reg_write,
    input logic [1:0] wb_sel,

    input logic [31:0] instr_in,
    input logic [31:0] dmem_data_out,

    output logic [31:0] imem_address,
    output logic [31:0] dmem_address,
    output logic [31:0] dmem_data_in,

    output logic [31:0] pc,
    output logic [31:0] instr,
    output logic [31:0] alu_result,
    output logic [31:0] aluout
);

    logic [31:0] A, B, MDR;
    logic [31:0] imm;
    logic [31:0] instr_pc;

    logic [31:0] alu_a, alu_b;
    logic [31:0] reg_wdata;
    logic [31:0] pc_next;

    logic alu_zero;
    logic branch_taken;

    logic [31:0] reg_a, reg_b;

    // pc
    always_ff @(posedge clk) begin
        if (reset)
            pc <= 32'h00001000;
        else if (pc_write || (pc_cond_write && branch_taken))
            pc <= pc_next;
    end

    always_ff @(posedge clk) begin
        if (ir_write) begin
            instr <= instr_in;
            instr_pc <= pc - 32'd4;
        end
    end

    // operand registers
    always_ff @(posedge clk) begin
        if (a_write)
            A <= reg_a;

        if (b_write)
            B <= reg_b;
    end

    // mem data reg
    always_ff @(posedge clk) begin
        if (mdr_write)
            MDR <= dmem_data_out;
    end

    // ALU output register
    always_ff @(posedge clk) begin
        if (aluout_write)
            aluout <= alu_result;
    end

    // reg file
    regfile rf (
        .clk(clk),
        .we(reg_write),
        .rs1(instr[19:15]),
        .rs2(instr[24:20]),
        .rd(instr[11:7]),
        .wd(reg_wdata),
        .rd1(reg_a),
        .rd2(reg_b)
    );

    // immed generator
    immediate immgen (
        .instr(instr),
        .imm(imm)
    );

    // alu input A:
    // 00 = register A
    // 01 = PC
    // 10 = address of now instruction
    always_comb begin
        case (alu_src_a)
            2'b00: alu_a = A;
            2'b01: alu_a = pc;
            2'b10: alu_a = instr_pc;
            default: alu_a = 32'd0;
        endcase
    end

    // alu input B
    always_comb begin
        case (alu_src_b)
            2'b00: alu_b = B;
            2'b01: alu_b = 32'd4;
            2'b10: alu_b = imm;
            default: alu_b = 32'd0;
        endcase
    end

    // alu
    alu alu_unit (
        .a(alu_a),
        .b(alu_b),
        .alu_ctrl(alu_ctrl),
        .result(alu_result),
        .zero(alu_zero)
    );

    // branch comparison
    always_comb begin
        case (instr[14:12])
            3'b000: branch_taken = (A == B);                    // BEQ
            3'b001: branch_taken = (A != B);                    // BNE
            3'b100: branch_taken = ($signed(A) < $signed(B));   // BLT
            3'b101: branch_taken = ($signed(A) >= $signed(B));  // BGE
            3'b110: branch_taken = (A < B);                     // BLTU
            3'b111: branch_taken = (A >= B);                    // BGEU
            default: branch_taken = 1'b0;
        endcase
    end

    // pc source
    always_comb begin
        case (pc_source)
            2'b00: pc_next = alu_result;
            2'b01: pc_next = aluout;
            2'b10: pc_next = pc + 32'd4;
            2'b11: pc_next = {alu_result[31:1], 1'b0};
            default: pc_next = alu_result;
        endcase
    end

    // reg writeback
    always_comb begin
        case (wb_sel)
            2'b00: reg_wdata = aluout;
            2'b01: reg_wdata = MDR;
            2'b10: reg_wdata = instr_pc + 32'd4;
            2'b11: reg_wdata = imm;
            default: reg_wdata = 32'd0;
        endcase
    end

    // mem interface
    assign imem_address = pc;
    assign dmem_address = aluout;
    assign dmem_data_in = B;

endmodule
