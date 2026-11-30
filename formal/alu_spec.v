// Reference model of alu, written directly from handbook Section 18 using Verilog operators.
// Independent of rtl/alu.v: no shared adder, no bit-reversal shifter, different overflow formula.
module alu_spec (
   input  wire [15:0] a, b,
   input  wire [3:0]  op,
   output reg  [15:0] y,
   output wire        zero, neg,
   output reg         carry, ovf
);
   wire [16:0]        uadd = {1'b0, a} + {1'b0, b};       // unsigned sum with carry out
   wire [16:0]        sadd = {a[15], a} + {b[15], b};     // sign-extended sum
   wire [16:0]        ssub = {a[15], a} - {b[15], b};     // sign-extended difference
   wire signed [15:0] as   = a;
   wire [15:0]        sra  = as >>> b[3:0];

  always @* begin
    y = 16'd0; carry = 1'b0; ovf = 1'b0;                   // flags are 0 except for ADD/SUB
    case (op)
      4'd0: begin y = a + b; carry = uadd[16];  ovf = sadd[16] ^ sadd[15]; end   // ADD
      4'd1: begin y = a - b; carry = (a >= b);  ovf = ssub[16] ^ ssub[15]; end   // SUB: carry = no borrow
      4'd2: y = a << b[3:0];                                                    // SLL
      4'd3: y = {15'd0, $signed(a) < $signed(b)};                               // SLT
      4'd4: y = {15'd0, a < b};                                                 // SLTU
      4'd5: y = a ^ b;                                                          // XOR
      4'd6: y = a >> b[3:0];                                                    // SRL
      4'd7: y = sra;                                                            // SRA
      4'd8: y = a | b;                                                          // OR
      4'd9: y = a & b;                                                          // AND
      default: y = 16'd0;                                                       // codes 10-15
    endcase
  end
  assign zero = (y == 16'd0);
  assign neg  = y[15];
endmodule
