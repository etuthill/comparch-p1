
module alu (
    input logic [31:0] a,
    input logic [31:0] b,
    input logic [3:0] alu_ctrl,
    output logic [31:0] result,
    output logic zero
);

    always_comb begin
        case (alu_ctrl)

            4'b0000: result = a + b; // add
            4'b0001: result = a - b; // sub
            4'b0010: result = a & b; // and
            4'b0011: result = a | b; // or
            4'b0100: result = a ^ b; //xor
            4'b0101: result = a << b[4:0]; // sll
            4'b0110: result = a >> b[4:0]; // slr
            4'b0111: result = $signed(a) >>> b[4:0]; // sra
            4'b1000: result = ($signed(a) < $signed(b)) ? 1 : 0;
            4'b1001: result = (a < b) ? 1 : 0;

            default: result = 32'd0;

        endcase
    end

    assign zero = (result == 0);

endmodule
