`timescale 1ns/1ps

module tb_load_store;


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
                $fatal(1, "load_store test failed");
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
            check_reg(1,  32'h00000100);
            check_reg(2,  32'hFFFFFF80);
            check_reg(3,  32'hFFFFFFFE);
            check_reg(4,  32'hFFFFFF80);
            check_reg(5,  32'h00000080);
            check_reg(6,  32'hFFFFFF80);
            check_reg(7,  32'h0000FF80);
            check_reg(8,  32'hFFFFFF80);
            check_reg(9,  32'hFFFFFF80);
            check_reg(10, 32'h00000080);
            check_reg(11, 32'hFFFFFFFE);
            check_reg(12, 32'h0000FFFE);
            check_reg(13, 32'hFFFFFFFE);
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

        $dumpfile("load_store.vcd");
        dump_common();
        $dumpvars(0, dut.mem_write);

        #1;


        // 0x100
        load_instr(0,  enc_I(12'h100, 5'd0, 3'b000, 5'd1, 7'b0010011)); // addi x1,x0,0x100
        load_instr(1,  enc_I(12'hF80, 5'd0, 3'b000, 5'd2, 7'b0010011)); // addi x2,x0,-128
        load_instr(2,  enc_I(12'hFFE, 5'd0, 3'b000, 5'd3, 7'b0010011)); // addi x3,x0,-2

        // word store and signed/unsigned loads
        load_instr(3,  enc_S(12'd0, 5'd2, 5'd1, 3'b010)); // sw x2,0(x1)
        load_instr(4,  enc_I(12'd0, 5'd1, 3'b000, 5'd4, 7'b0000011)); // lb x4,0(x1)
        load_instr(5,  enc_I(12'd0, 5'd1, 3'b100, 5'd5, 7'b0000011)); // lbu x5,0(x1)
        load_instr(6,  enc_I(12'd0, 5'd1, 3'b001, 5'd6, 7'b0000011)); // lh x6,0(x1)
        load_instr(7,  enc_I(12'd0, 5'd1, 3'b101, 5'd7, 7'b0000011)); // lhu x7,0(x1)
        load_instr(8,  enc_I(12'd0, 5'd1, 3'b010, 5'd8, 7'b0000011)); // lw x8,0(x1)

        // byte store, then signed and unsigned byte loads
        load_instr(9,  enc_S(12'd4, 5'd2, 5'd1, 3'b000)); // sb x2,4(x1)
        load_instr(10, enc_I(12'd4, 5'd1, 3'b000, 5'd9, 7'b0000011)); // lb x9,4(x1)
        load_instr(11, enc_I(12'd4, 5'd1, 3'b100, 5'd10, 7'b0000011)); // lbu x10,4(x1)

        // hw store, then signed and unsigned halfword loads
        load_instr(12, enc_S(12'd6, 5'd3, 5'd1, 3'b001)); // sh x3,6(x1)
        load_instr(13, enc_I(12'd6, 5'd1, 3'b001, 5'd11, 7'b0000011)); // lh x11,6(x1)
        load_instr(14, enc_I(12'd6, 5'd1, 3'b101, 5'd12, 7'b0000011)); // lhu x12,6(x1)

        // Another word store/load pair
        load_instr(15, enc_S(12'd8, 5'd3, 5'd1, 3'b010)); // sw x3,8(x1)
        load_instr(16, enc_I(12'd8, 5'd1, 3'b010, 5'd13, 7'b0000011)); // lw x13,8(x1)

        load_instr(17, enc_J(21'd0, 5'd0)); // jal x0,0


        start_cpu();
        finish_after(350, "load_store");
    end

endmodule
