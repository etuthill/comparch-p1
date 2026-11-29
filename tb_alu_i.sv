
`timescale 1ns/1ps

module tb_alu_i;

    logic clk;
    logic reset;

    logic [31:0] pc_debug;
    logic [31:0] instr_debug;
    logic [3:0] state_debug;

    logic led, red, green, blue;

    cpu dut (
        .clk(clk),
        .reset(reset),
        .pc_debug(pc_debug),
        .instr_debug(instr_debug),
        .state_debug(state_debug),
        .led(led),
        .red(red),
        .green(green),
        .blue(blue)
    );

    always #5 clk = ~clk;

    function automatic [31:0] enc_I(
        input [11:0] imm,
        input [4:0] rs1,
        input [2:0] funct3,
        input [4:0] rd,
        input [6:0] opcode
    );
        enc_I = {imm, rs1, funct3, rd, opcode};
    endfunction

    function automatic [31:0] enc_J(
        input [20:0] imm,
        input [4:0] rd
    );
        enc_J = {
            imm[20], imm[10:1], imm[11], imm[19:12],
            rd, 7'b1101111
        };
    endfunction

    task automatic load_instr(
        input integer index,
        input logic [31:0] instruction
    );
        begin
            dut.mem.imem0.memory[index] = instruction[7:0];
            dut.mem.imem1.memory[index] = instruction[15:8];
            dut.mem.imem2.memory[index] = instruction[23:16];
            dut.mem.imem3.memory[index] = instruction[31:24];
        end
    endtask

    task automatic dump_common;
        begin
            $dumpvars(0, clk);
            $dumpvars(0, reset);
            $dumpvars(0, pc_debug);
            $dumpvars(0, instr_debug);
            $dumpvars(0, state_debug);
            $dumpvars(0, dut.dp.A);
            $dumpvars(0, dut.dp.B);
            $dumpvars(0, dut.dp.alu_result);
            $dumpvars(0, dut.dp.aluout);
            $dumpvars(0, dut.dp.reg_wdata);
            $dumpvars(0, dut.ctrl.alu_ctrl);
            $dumpvars(0, dut.ctrl.reg_write);
            $dumpvars(0, dut.ctrl.pc_write);
            $dumpvars(0, dut.ctrl.pc_cond_write);
            $dumpvars(0, dut.ctrl.pc_source);
        end
    endtask

    task automatic start_cpu;
        begin
            repeat (3) @(posedge clk);
            @(negedge clk);
            reset = 0;
        end
    endtask

    task automatic check_reg(
        input integer reg_num,
        input logic [31:0] expected
    );
        logic [31:0] actual;
        begin
            actual = dut.dp.rf.regs[reg_num];

            if (actual !== expected) begin
                $display(
                    "FAIL: x%0d expected %08h, got %08h",
                    reg_num, expected, actual
                );
                $fatal(1, "Register verification failed.");
            end
            else begin
                $display(
                    "PASS: x%0d = %08h",
                    reg_num, actual
                );
            end
        end
    endtask

    // Verify
    task automatic check_results;
        begin
            $display("");

            check_reg(1,  32'hFFFFFFF8); // x1 = -8
            check_reg(2,  32'h00000003); // x2 = 3
            check_reg(3,  32'h00000004); // ADDI
            check_reg(4,  32'h00000001); // SLTI
            check_reg(5,  32'h00000000); // SLTIU
            check_reg(6,  32'hFFFFFFF7); // XORI
            check_reg(7,  32'hFFFFFFFF); // ORI
            check_reg(8,  32'h00000008); // ANDI
            check_reg(9,  32'hFFFFFFE0); // SLLI
            check_reg(10, 32'h3FFFFFFE); // SRLI
            check_reg(11, 32'hFFFFFFFE); // SRAI

            $display("");
        end
    endtask

    task automatic finish_after(
        input integer ncycles,
        input string test_name
    );
        begin
            repeat (ncycles) @(posedge clk);
            @(negedge clk);

            check_results();

            $display("%s: TESTS PASSED", test_name);

            $finish;
        end
    endtask

    initial begin
        clk = 0;
        reset = 1;

        $dumpfile("alu_i.vcd");
        dump_common();

        #1;


        load_instr(0,  enc_I(12'hFF8, 5'd0, 3'b000, 5'd1, 7'b0010011)); // addi x1,x0,-8
        load_instr(1,  enc_I(12'd3,   5'd0, 3'b000, 5'd2, 7'b0010011)); // addi x2,x0,3
        load_instr(2,  enc_I(12'd12,  5'd1, 3'b000, 5'd3, 7'b0010011)); // addi x3,x1,12 = 4
        load_instr(3,  enc_I(12'd0,   5'd1, 3'b010, 5'd4, 7'b0010011)); // slti x4,x1,0 = 1
        load_instr(4,  enc_I(12'd1,   5'd1, 3'b011, 5'd5, 7'b0010011)); // sltiu x5,x1,1 = 0
        load_instr(5,  enc_I(12'h00F, 5'd1, 3'b100, 5'd6, 7'b0010011)); // xori x6,x1,15
        load_instr(6,  enc_I(12'h00F, 5'd1, 3'b110, 5'd7, 7'b0010011)); // ori x7,x1,15
        load_instr(7,  enc_I(12'h00F, 5'd1, 3'b111, 5'd8, 7'b0010011)); // andi x8,x1,15
        load_instr(8,  enc_I(12'h002, 5'd1, 3'b001, 5'd9, 7'b0010011)); // slli x9,x1,2
        load_instr(9,  enc_I(12'h002, 5'd1, 3'b101, 5'd10, 7'b0010011)); // srli x10,x1,2
        load_instr(10, enc_I(12'h402, 5'd1, 3'b101, 5'd11, 7'b0010011)); // srai x11,x1,2
        load_instr(11, enc_J(21'd0, 5'd0)); // jal x0,0

        start_cpu();

        finish_after(300, "alu_i");
    end

endmodule
