
module cpu #(
    parameter IMEM_INIT_FILE_PREFIX = "",
    parameter DMEM_INIT_FILE_PREFIX = "",
    parameter CLK_FREQ = 12000000
)(
    input logic clk,
    input logic reset,

    output logic [31:0] pc_debug,
    output logic [31:0] instr_debug,
    output logic [3:0] state_debug,

    output logic led,
    output logic red,
    output logic green,
    output logic blue
);

    logic ir_write;
    logic a_write;
    logic b_write;
    logic aluout_write;
    logic mdr_write;

    logic pc_write;
    logic pc_cond_write;
    logic [1:0] pc_source;

    logic [1:0] alu_src_a;
    logic [1:0] alu_src_b;
    logic [3:0] alu_ctrl;

    logic reg_write;
    logic [1:0] wb_sel;

    logic mem_write;

    logic [31:0] imem_address;
    logic [31:0] imem_data_out;

    logic [31:0] dmem_address;
    logic [31:0] dmem_data_in;
    logic [31:0] dmem_data_out;

    logic [31:0] alu_result;
    logic [31:0] aluout;

    logic mem_reset_unused;

    controller ctrl (
        .clk(clk),
        .reset(reset),
        .instr(instr_debug),

        .ir_write(ir_write),
        .a_write(a_write),
        .b_write(b_write),
        .aluout_write(aluout_write),
        .mdr_write(mdr_write),

        .pc_write(pc_write),
        .pc_cond_write(pc_cond_write),
        .pc_source(pc_source),

        .alu_src_a(alu_src_a),
        .alu_src_b(alu_src_b),
        .alu_ctrl(alu_ctrl),

        .reg_write(reg_write),
        .wb_sel(wb_sel),

        .mem_write(mem_write),
        .state_debug(state_debug)
    );

    datapath dp (
        .clk(clk),
        .reset(reset),

        .ir_write(ir_write),
        .a_write(a_write),
        .b_write(b_write),
        .aluout_write(aluout_write),
        .mdr_write(mdr_write),

        .pc_write(pc_write),
        .pc_cond_write(pc_cond_write),
        .pc_source(pc_source),

        .alu_src_a(alu_src_a),
        .alu_src_b(alu_src_b),
        .alu_ctrl(alu_ctrl),

        .reg_write(reg_write),
        .wb_sel(wb_sel),

        .instr_in(imem_data_out),
        .dmem_data_out(dmem_data_out),

        .imem_address(imem_address),
        .dmem_address(dmem_address),
        .dmem_data_in(dmem_data_in),

        .pc(pc_debug),
        .instr(instr_debug),
        .alu_result(alu_result),
        .aluout(aluout)
    );

    memory #(
        .IMEM_INIT_FILE_PREFIX(IMEM_INIT_FILE_PREFIX),
        .DMEM_INIT_FILE_PREFIX(DMEM_INIT_FILE_PREFIX),
        .CLK_FREQ(CLK_FREQ)
    ) mem (
        .clk(clk),

        .funct3(instr_debug[14:12]),
        .dmem_wren(mem_write),
        .dmem_address(dmem_address),
        .dmem_data_in(dmem_data_in),
        .dmem_data_out(dmem_data_out),

        .imem_address(imem_address),
        .imem_data_out(imem_data_out),

        .reset(mem_reset_unused),

        .led(led),
        .red(red),
        .green(green),
        .blue(blue)
    );

endmodule
