`default_nettype none
`include "rv16_defs.vh"

module shifter (
    input  wire [15:0] x,
    input  wire [3:0]  shamt,
    input  wire        right, arith,
    output wire [15:0] y
);

    wire [15:0] xr;       // bit-reversed input for left shifts
    wire [15:0] s0, s1, s2, s3;
    wire        fill = right & arith & x[15];
    wire [15:0] xin; //intermediate wire to select x for right and xr for left shifts 

    genvar i;

    generate
    for (i = 0; i < 16; i = i + 1) begin : gen_reversed
        assign xr[i] = x[15-i];
        assign y[i] = (right)? s3[i]:s3[15-i];
    end
    endgenerate

    assign xin = (right)? x:xr;
    assign s0 = (shamt[0])? {fill, xin[15:1]}:xin;
    assign s1 = (shamt[1])? {{2{fill}}, s0[15:2]}:s0;
    assign s2 = (shamt[2])? {{4{fill}}, s1[15:4]}:s1;
    assign s3 = (shamt[3])? {{8{fill}}, s2[15:8]}:s2;


endmodule

`default_nettype wire
