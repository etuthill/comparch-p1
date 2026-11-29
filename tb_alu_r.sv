
`timescale 1ns/1ps

module tb_alu_r;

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

    function automatic [31:0] enc_J(
        input [20:0] imm,
        input [4:0] rd
    );
        enc_J = {
            imm[20],
            imm[10:1],
            imm[11],
            imm[19:12],
            rd,
            7'b1101111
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
                $fatal(1, "alu_r test failed");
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

            check_reg(1,  32'hFFFFFFF9);
            check_reg(2,  32'h00000003);
            check_reg(3,  32'hFFFFFFFC);
            check_reg(4,  32'hFFFFFFF6);
            check_reg(5,  32'h00000018);
            check_reg(6,  32'h00000001);
            check_reg(7,  32'h00000000);
            check_reg(8,  32'hFFFFFFFA);
            check_reg(9,  32'h1FFFFFFF);
            check_reg(10, 32'hFFFFFFFF);
            check_reg(11, 32'hFFFFFFFB);
            check_reg(12, 32'h00000001);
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

        $dumpfile("alu_r.vcd");
        $dumpvars(0, tb_alu_r.clk);
        $dumpvars(0, tb_alu_r.reset);
        $dumpvars(0, tb_alu_r.pc_debug);
        $dumpvars(0, tb_alu_r.instr_debug);
        $dumpvars(0, tb_alu_r.state_debug);
        $dumpvars(0, tb_alu_r.dut.dp.A);
        $dumpvars(0, tb_alu_r.dut.dp.B);
        $dumpvars(0, tb_alu_r.dut.dp.alu_result);
        $dumpvars(0, tb_alu_r.dut.dp.aluout);
        $dumpvars(0, tb_alu_r.dut.dp.reg_wdata);
        $dumpvars(0, tb_alu_r.dut.ctrl.alu_ctrl);
        $dumpvars(0, tb_alu_r.dut.ctrl.reg_write);

        #1;

        // Initialize operands
        load_instr(0, enc_I(12'hFF9, 5'd0, 3'b000, 5'd1, 7'b0010011)); // addi x1,x0,-7
        load_instr(1, enc_I(12'd3, 5'd0, 3'b000, 5'd2, 7'b0010011)); // addi x2,x0,3

        // Register-register ALU operations
        load_instr(2, enc_R(7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3)); // add
        load_instr(3, enc_R(7'b0100000, 5'd2, 5'd1, 3'b000, 5'd4)); // sub
        load_instr(4, enc_R(7'b0000000, 5'd2, 5'd2, 3'b001, 5'd5)); // sll
        load_instr(5, enc_R(7'b0000000, 5'd2, 5'd1, 3'b010, 5'd6)); // slt
        load_instr(6, enc_R(7'b0000000, 5'd2, 5'd1, 3'b011, 5'd7)); // sltu
        load_instr(7, enc_R(7'b0000000, 5'd2, 5'd1, 3'b100, 5'd8)); // xor
        load_instr(8, enc_R(7'b0000000, 5'd2, 5'd1, 3'b101, 5'd9)); // srl
        load_instr(9, enc_R(7'b0100000, 5'd2, 5'd1, 3'b101, 5'd10)); // sra
        load_instr(10, enc_R(7'b0000000, 5'd2, 5'd1, 3'b110, 5'd11)); // or
        load_instr(11, enc_R(7'b0000000, 5'd2, 5'd1, 3'b111, 5'd12)); // and

        load_instr(12, enc_J(21'd0, 5'd0)); // jal x0,0

        start_cpu();
        finish_after(180, "alu_r");
    end

endmodule
