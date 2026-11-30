`default_nettype none
`include "rv16_defs.vh"

module alu (
    input  wire [15:0] a, b,
    input  wire [3:0]  op,
    output reg  [15:0] y,
    output wire        zero, neg,
    output reg         carry, ovf
);

    wire sub = (op == `ALU_SUB) | (op == `ALU_SLT) | (op == `ALU_SLTU); //sub signal
    wire [16:0] sum = {1'b0, a} + {1'b0, b ^ {16{sub}}} + {16'd0, sub}; //adder
    wire [15:0] sh_y;

    shifter u_sh (
        .x(a),
        .shamt(b[3:0]),
        .right(op != `ALU_SLL),
        .arith(op == `ALU_SRA),
        .y(sh_y)
    );

    always @* begin
        y = 16'd0;
        carry = 1'b0;
        ovf = 1'b0;

        case (op)
            `ALU_ADD: begin 
                y = sum[15:0];
                carry = sum[16];
                ovf = (~(a[15] ^ b[15])) & (a[15] ^ sum[15]);
            end
            `ALU_SUB: begin 
                y = sum[15:0];
                carry = sum[16];
                ovf = (a[15] ^ b[15]) & (a[15] ^ sum[15]);
            end
            `ALU_SLL: y = sh_y;
            `ALU_SLT: y = {15'd0, (sum[15] ^ ((a[15] ^ b[15]) & (a[15] ^ sum[15])))};
            `ALU_SLTU: y = {15'b0, ~sum[16]};
            `ALU_XOR: y = a^b;
            `ALU_SRL: y = sh_y;
            `ALU_SRA: y = sh_y;
            `ALU_OR: y = a | b;
            `ALU_AND: y = a&b;

            default: y = 16'd0;
        endcase
    end
    
    assign zero = (y == 16'd0);
    assign neg = y[15];
    

endmodule

`default_nettype wire
