// Reference model of shifter from the handbook port table, using << >> >>>.
// right=0 is a logical left shift (arith is only defined with right=1).
module shifter_spec (
   input  wire [15:0] x,
   input  wire [3:0]  shamt,
   input  wire        right, arith,
   output wire [15:0] y
);
   wire signed [15:0] xs  = x;
   wire [15:0]        sll = x << shamt;
   wire [15:0]        srl = x >> shamt;
   wire [15:0]        sra = xs >>> shamt;
   assign y = !right ? sll : (arith ? sra : srl);
endmodule
