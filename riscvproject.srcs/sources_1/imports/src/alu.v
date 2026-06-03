`timescale 1ns / 1ps

module alu(
    input  [31:0] a,
    input  [31:0] b,
    input  [3:0]  ctrl,
    output reg [31:0] result,
    output        zero,
    output        negative,
    output        carry_out
);

    assign zero = (result == 32'b0);
    assign negative = result[31];
    assign carry_out = (ctrl == 4'b0001) ? (a < b) : 1'b0;

    always @(*) begin
        case (ctrl)
            4'b0000: result = a + b;
            4'b0001: result = a - b;
            4'b0010: result = a & b;
            4'b0011: result = a | b;
            4'b0100: result = a ^ b;
            4'b0101: result = a << b[4:0];
            4'b0110: result = a >> b[4:0];
            4'b0111: result = $signed(a) >>> b[4:0];
            4'b1000: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            4'b1001: result = (a < b) ? 32'd1 : 32'd0;
            default: result = 32'b0;
        endcase
    end

endmodule
