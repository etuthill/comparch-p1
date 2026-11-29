
module controller (
    input logic clk,
    input logic reset,
    input logic [31:0] instr,

    output logic ir_write,
    output logic a_write,
    output logic b_write,
    output logic aluout_write,
    output logic mdr_write,

    output logic pc_write,
    output logic pc_cond_write,
    output logic [1:0] pc_source,

    output logic [1:0] alu_src_a,
    output logic [1:0] alu_src_b,
    output logic [3:0] alu_ctrl,

    output logic reg_write,
    output logic [1:0] wb_sel,

    output logic mem_write,
    output logic [3:0] state_debug
);

    typedef enum logic [3:0] {
        FETCH,
        FETCH_WAIT,
        DECODE,
        EXEC_R,
        EXEC_I,
        EXEC_ADDR,
        MEM_READ,
        MEM_READ_WAIT,
        MEM_WB,
        MEM_WRITE,
        ALU_WB,
        BRANCH,
        JUMP,
        LUI_WB,
        AUIPC
    } state_t;

    state_t state, next_state;

    function automatic logic [3:0] decode_alu(
        input logic [31:0] instruction,
        input logic is_immediate
    );
        begin
            case (instruction[14:12])
                3'b000: begin
                    if (!is_immediate && instruction[31:25] == 7'b0100000)
                        decode_alu = 4'b0001;
                    else
                        decode_alu = 4'b0000;
                end

                3'b001: decode_alu = 4'b0101;
                3'b010: decode_alu = 4'b1000;
                3'b011: decode_alu = 4'b1001;
                3'b100: decode_alu = 4'b0100;

                3'b101: begin
                    if (instruction[31:25] == 7'b0100000)
                        decode_alu = 4'b0111;
                    else
                        decode_alu = 4'b0110;
                end

                3'b110: decode_alu = 4'b0011;
                3'b111: decode_alu = 4'b0010;

                default: decode_alu = 4'b0000;
            endcase
        end
    endfunction

    always_ff @(posedge clk) begin
        if (reset)
            state <= FETCH;
        else
            state <= next_state;
    end

    always_comb begin
        next_state = FETCH;

        case (state)
            FETCH:
                next_state = FETCH_WAIT;

            FETCH_WAIT:
                next_state = DECODE;

            DECODE: begin
                case (instr[6:0])
                    7'b0110011: next_state = EXEC_R;
                    7'b0010011: next_state = EXEC_I;
                    7'b0000011: next_state = EXEC_ADDR;
                    7'b0100011: next_state = EXEC_ADDR;
                    7'b1100011: next_state = BRANCH;
                    7'b1101111: next_state = JUMP;
                    7'b1100111: next_state = JUMP;
                    7'b0110111: next_state = LUI_WB;
                    7'b0010111: next_state = AUIPC;
                    default:    next_state = FETCH;
                endcase
            end

            EXEC_ADDR: begin
                if (instr[6:0] == 7'b0000011)
                    next_state = MEM_READ;
                else
                    next_state = MEM_WRITE;
            end

            EXEC_R, EXEC_I:
                next_state = ALU_WB;

            MEM_READ:
                next_state = MEM_READ_WAIT;

            MEM_READ_WAIT:
                next_state = MEM_WB;

            AUIPC:
                next_state = ALU_WB;

            MEM_WB, MEM_WRITE, ALU_WB,
            BRANCH, JUMP, LUI_WB:
                next_state = FETCH;

            default:
                next_state = FETCH;
        endcase
    end

    always_comb begin
        ir_write       = 0;
        a_write        = 0;
        b_write        = 0;
        aluout_write   = 0;
        mdr_write      = 0;

        pc_write       = 0;
        pc_cond_write  = 0;
        pc_source      = 2'b00;

        alu_src_a      = 2'b00;
        alu_src_b      = 2'b00;
        alu_ctrl       = 4'b0000;

        reg_write      = 0;
        wb_sel         = 2'b00;

        mem_write      = 0;

        case (state)

            FETCH: begin
                alu_src_a = 2'b01;
                alu_src_b = 2'b01;
                alu_ctrl  = 4'b0000;
                pc_write  = 1;
            end

            FETCH_WAIT: begin
                ir_write = 1;
            end

            DECODE: begin
                a_write = 1;
                b_write = 1;
            end

            EXEC_R: begin
                alu_src_a = 2'b00;
                alu_src_b = 2'b00;
                alu_ctrl = decode_alu(instr, 0);
                aluout_write = 1;
            end

            EXEC_I: begin
                alu_src_a = 2'b00;
                alu_src_b = 2'b10;
                alu_ctrl = decode_alu(instr, 1);
                aluout_write = 1;
            end

            EXEC_ADDR: begin
                alu_src_a = 2'b00;
                alu_src_b = 2'b10;
                alu_ctrl = 4'b0000;
                aluout_write = 1;
            end

            MEM_WRITE: begin
                mem_write = 1;
            end

            MEM_READ_WAIT: begin
                mdr_write = 1;
            end

            MEM_WB: begin
                reg_write = 1;
                wb_sel = 2'b01;
            end

            ALU_WB: begin
                reg_write = 1;
                wb_sel = 2'b00;
            end

            BRANCH: begin
                alu_src_a = 2'b10;
                alu_src_b = 2'b10;
                alu_ctrl = 4'b0000;
                pc_cond_write = 1;
            end

            JUMP: begin
                alu_src_b = 2'b10;
                alu_ctrl = 4'b0000;
                pc_write = 1;
                reg_write = 1;
                wb_sel = 2'b10;

                if (instr[6:0] == 7'b1101111) begin
                    alu_src_a = 2'b10;
                    pc_source = 2'b00;
                end
                else begin
                    alu_src_a = 2'b00;
                    pc_source = 2'b11;
                end
            end

            LUI_WB: begin
                reg_write = 1;
                wb_sel = 2'b11;
            end

            AUIPC: begin
                alu_src_a = 2'b10;
                alu_src_b = 2'b10;
                alu_ctrl = 4'b0000;
                aluout_write = 1;
            end

        endcase
    end

    assign state_debug = state;

endmodule
