`timescale 1ns/1ps

module tb_branches;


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

    function automatic [31:0] enc_R(
        input [6:0] funct7,
        input [4:0] rs2,
        input [4:0] rs1,
        input [2:0] funct3,
        input [4:0] rd
    );
        enc_R = {funct7, rs2, rs1, funct3, rd, 7'b0110011};
    endfunction

    function automatic [31:0] enc_I(
        input [11:0] imm,
        input [4:0] rs1,
        input [2:0] funct3,
        input [4:0] rd,
        input [6:0] opcode
    );
        enc_I = {imm, rs1, funct3, rd, opcode};
    endfunction

    function automatic [31:0] enc_S(
        input [11:0] imm,
        input [4:0] rs2,
        input [4:0] rs1,
        input [2:0] funct3
    );
        enc_S = {imm[11:5], rs2, rs1, funct3, imm[4:0], 7'b0100011};
    endfunction

    function automatic [31:0] enc_B(
        input [12:0] imm,
        input [4:0] rs2,
        input [4:0] rs1,
        input [2:0] funct3
    );
        enc_B = {
            imm[12], imm[10:5], rs2, rs1, funct3,
            imm[4:1], imm[11], 7'b1100011
        };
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

    function automatic [31:0] enc_U(
        input [19:0] imm,
        input [4:0] rd,
        input [6:0] opcode
    );
        enc_U = {imm, rd, opcode};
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
        begin
            if (dut.dp.rf.regs[reg_num] !== expected) begin
                $display("FAIL: x%0d expected %08h, got %08h",
                    reg_num, expected, dut.dp.rf.regs[reg_num]);
                $fatal(1, "branches test failed");
            end
            else begin
                $display("PASS: x%0d = %08h",
                    reg_num, dut.dp.rf.regs[reg_num]);
            end
        end
    endtask

    task automatic check_results;
        begin
            $display("");

            check_reg(1,  32'h00000005);
            check_reg(2,  32'h00000005);
            check_reg(3,  32'hFFFFFFFF);
            check_reg(4,  32'h00000001);

            check_reg(10, 32'h00000000);
            check_reg(11, 32'h00000007);
            check_reg(12, 32'h00000000);
            check_reg(13, 32'h0000000D);
            check_reg(14, 32'h00000000);
            check_reg(15, 32'h0000000F);
            check_reg(16, 32'h00000000);
            check_reg(17, 32'h00000011);
            check_reg(18, 32'h00000012);
            check_reg(19, 32'h00000000);
            check_reg(20, 32'h00000000);
            check_reg(21, 32'h00000015);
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
        dut.dp.rf.regs[10] = 32'd0;
        dut.dp.rf.regs[12] = 32'd0;
        dut.dp.rf.regs[14] = 32'd0;
        dut.dp.rf.regs[16] = 32'd0;
        dut.dp.rf.regs[19] = 32'd0;
        dut.dp.rf.regs[21] = 32'd0;
        dut.dp.rf.regs[20] = 32'd0;

        $dumpfile("branches.vcd");
        dump_common();

        #1;


        load_instr(0,  enc_I(12'd5,   5'd0, 3'b000, 5'd1, 7'b0010011)); // x1=5
        load_instr(1,  enc_I(12'd5,   5'd0, 3'b000, 5'd2, 7'b0010011)); // x2=5
        load_instr(2,  enc_I(12'hFFF, 5'd0, 3'b000, 5'd3, 7'b0010011)); // x3=-1
        load_instr(3,  enc_I(12'd1,   5'd0, 3'b000, 5'd4, 7'b0010011)); // x4=1

        load_instr(4,  enc_B(13'd8, 5'd2, 5'd1, 3'b000)); // beq x1,x2,+8 taken
        load_instr(5,  enc_I(12'd99, 5'd0, 3'b000, 5'd10, 7'b0010011)); // skipped
        load_instr(6,  enc_B(13'd8, 5'd2, 5'd1, 3'b001)); // bne x1,x2,+8 not taken
        load_instr(7,  enc_I(12'd7, 5'd0, 3'b000, 5'd11, 7'b0010011)); // executes

        load_instr(8,  enc_B(13'd8, 5'd4, 5'd1, 3'b001)); // bne x1,x4,+8 taken
        load_instr(9,  enc_I(12'd99, 5'd0, 3'b000, 5'd12, 7'b0010011)); // skipped
        load_instr(10, enc_B(13'd8, 5'd4, 5'd1, 3'b000)); // beq x1,x4,+8 not taken
        load_instr(11, enc_I(12'd13, 5'd0, 3'b000, 5'd13, 7'b0010011)); // executes

        load_instr(12, enc_B(13'd8, 5'd4, 5'd3, 3'b100)); // blt -1,1 taken
        load_instr(13, enc_I(12'd99, 5'd0, 3'b000, 5'd14, 7'b0010011)); // skipped
        load_instr(14, enc_B(13'd8, 5'd3, 5'd4, 3'b100)); // blt 1,-1 not taken
        load_instr(15, enc_I(12'd15, 5'd0, 3'b000, 5'd15, 7'b0010011)); // executes

        load_instr(16, enc_B(13'd8, 5'd3, 5'd4, 3'b101)); // bge 1,-1 taken
        load_instr(17, enc_I(12'd99, 5'd0, 3'b000, 5'd16, 7'b0010011)); // skipped
        load_instr(18, enc_B(13'd8, 5'd4, 5'd3, 3'b101)); // bge -1,1 not taken
        load_instr(19, enc_I(12'd17, 5'd0, 3'b000, 5'd17, 7'b0010011)); // executes

        load_instr(20, enc_B(13'd8, 5'd4, 5'd3, 3'b110)); // bltu 0xffffffff,1 not taken
        load_instr(21, enc_I(12'd18, 5'd0, 3'b000, 5'd18, 7'b0010011)); // executes
        load_instr(22, enc_B(13'd8, 5'd3, 5'd4, 3'b110)); // bltu 1,0xffffffff taken
        load_instr(23, enc_I(12'd99, 5'd0, 3'b000, 5'd19, 7'b0010011)); // skipped

        load_instr(24, enc_B(13'd8, 5'd4, 5'd3, 3'b111)); // bgeu 0xffffffff,1 taken
        load_instr(25, enc_I(12'd99, 5'd0, 3'b000, 5'd20, 7'b0010011)); // skipped
        load_instr(26, enc_B(13'd8, 5'd3, 5'd4, 3'b111)); // bgeu 1,0xffffffff not taken
        load_instr(27, enc_I(12'd21, 5'd0, 3'b000, 5'd21, 7'b0010011)); // executes

        load_instr(28, enc_J(21'd0, 5'd0)); // jal x0,0


        start_cpu();
        finish_after(400, "branches");
    end

endmodule
