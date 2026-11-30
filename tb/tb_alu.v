`default_nettype none
`timescale 1ns/1ps
`include "rv16_defs.vh"

module tb_alu;

    reg  [15:0] a, b;
    reg  [3:0]  op;

    wire [15:0] y;
    wire zero, neg, carry, ovf;

    integer errors;
    integer errors_before;
    integer i, j, k;
    integer seed;
    integer random_op;

    reg [15:0] expected_y;
    reg expected_zero, expected_neg;
    reg expected_carry, expected_ovf;
    reg [16:0] temp;

    reg [15:0] corner [0:5];

    alu dut (
        .a(a),
        .b(b),
        .op(op),
        .y(y),
        .zero(zero),
        .neg(neg),
        .carry(carry),
        .ovf(ovf)
    );

    // reference model, works out the expected y and flags then checks the dut
    task check_alu;
        input [15:0] aa, bb;
        input [3:0] operation;

        begin
            expected_y = 16'd0;
            expected_carry = 1'b0;
            expected_ovf = 1'b0;

            case (operation)

                `ALU_ADD: begin
                    temp = {1'b0, aa} + {1'b0, bb};   // 17 bits, top bit is the carry
                    expected_y = temp[15:0];
                    expected_carry = temp[16];

                    expected_ovf =
                        (~(aa[15] ^ bb[15])) & (aa[15] ^ expected_y[15]);
                end

                `ALU_SUB: begin
                    temp = {1'b0, aa} + {1'b0, ~bb} + 17'd1;   // a + ~b + 1

                    expected_y = temp[15:0];
                    expected_carry = temp[16];
                    expected_ovf = (aa[15] ^ bb[15]) & (aa[15] ^ expected_y[15]);
                end

                `ALU_SLL:
                    expected_y = aa << bb[3:0];   // operators are fine in the tb

                `ALU_SLT:
                    expected_y = ($signed(aa) < $signed(bb)) ? 16'd1 : 16'd0;

                `ALU_SLTU:
                    expected_y = (aa < bb) ? 16'd1 : 16'd0;

                `ALU_XOR:
                    expected_y = aa ^ bb;

                `ALU_SRL:
                    expected_y = aa >> bb[3:0];

                `ALU_SRA:
                    expected_y = $signed(aa) >>> bb[3:0];

                `ALU_OR:
                    expected_y = aa | bb;

                `ALU_AND:
                    expected_y = aa & bb;

                default:
                    expected_y = 16'd0;

            endcase

            expected_zero = (expected_y == 16'd0);
            expected_neg = expected_y[15];

            a = aa;
            b = bb;
            op = operation;
            #1;   // settle

            // an x on any output also counts as an error
            if ((y !== expected_y) || (zero !== expected_zero) || (neg !== expected_neg) ||
                (carry !== expected_carry) || (ovf !== expected_ovf) || ((^y) === 1'bx) ||
                ((^zero) === 1'bx) || ((^neg) === 1'bx) || ((^carry) === 1'bx) ||((^ovf) === 1'bx)) begin

                errors = errors + 1;

                // only print the first few
                if (errors <= 20)
                    $display("ALU ERROR: op=%h a=%h b=%h y=%h expected=%h carry=%b ovf=%b", operation, aa, bb, y, expected_y, carry, ovf);
            end
        end
    endtask

    initial begin

        errors = 0;
        seed = 32'h12345678;   // fixed so reruns match

        corner[0] = 16'h0000;
        corner[1] = 16'h0001;
        corner[2] = 16'h7FFF;   // max pos
        corner[3] = 16'h8000;   // min neg
        corner[4] = 16'h8001;
        corner[5] = 16'hFFFF;

        $dumpfile("tb_alu.vcd");
        $dumpvars(0, tb_alu);

        // task sheet vectors, 1 ns each
        $display("T07-TD: task-sheet timing diagram vectors v1-v6");
        errors_before = errors;
        check_alu(16'h7FFF, 16'h0001, `ALU_ADD);
        check_alu(16'h0000, 16'h0001, `ALU_SUB);
        check_alu(16'hFFFF, 16'h0001, `ALU_SLT);
        check_alu(16'hFFFF, 16'h0001, `ALU_SLTU);
        check_alu(16'h8000, 16'h0004, `ALU_SRA);
        check_alu(16'hF0F0, 16'h0FF0, `ALU_AND);
        if (errors == errors_before)
            $display("T07-TD: PASS");
        else
            $display("T07-TD: FAIL");

        // inputs back to 0 before the real tests
        a = 0;
        b = 0;
        op = 0;
        #2;

        $display("T07-1: ALU operations, corner cases and random vectors");

        errors_before = errors;

        // all 10 ops x all corner pairs
        for (i = 0; i < 10; i = i + 1)
            for (j = 0; j < 6; j = j + 1)
                for (k = 0; k < 6; k = k + 1)
                    check_alu(corner[j], corner[k], i);

        // random tests
        for (i = 0; i < 1000000; i = i + 1) begin

            a = $random(seed);
            b = $random(seed);

            random_op = ($random(seed) & 32'h7FFFFFFF) % 10;   // keep positive for %

            check_alu(a, b, random_op);
        end

        if (errors == errors_before)
            $display("T07-1: PASS");
        else
            $display("T07-1: FAIL");

        $display("T07-2: ADD/SUB carry, borrow, overflow and zero");

        errors_before = errors;

        check_alu(16'h7FFF, 16'h0001, `ALU_ADD);   // pos+pos ovf
        check_alu(16'h8000, 16'hFFFF, `ALU_ADD);   // neg+neg ovf
        check_alu(16'hFFFF, 16'h0001, `ALU_ADD);   // carry only
        check_alu(16'h0001, 16'h0001, `ALU_ADD);   // no carry
        check_alu(16'h7FFF, 16'hFFFF, `ALU_SUB);   // pos-neg ovf
        check_alu(16'h8000, 16'h0001, `ALU_SUB);   // neg-pos ovf
        check_alu(16'h0000, 16'h0001, `ALU_SUB);   // borrow
        check_alu(16'h0001, 16'h0000, `ALU_SUB);   // no borrow
        check_alu(16'h1234, 16'h1234, `ALU_SUB);   // zero

        if (errors == errors_before)
            $display("T07-2: PASS");
        else
            $display("T07-2: FAIL");

        $display("T07-3: Signed and unsigned comparisons");

        errors_before = errors;

        // 8000 vs 7FFF is where signed and unsigned differ
        check_alu(16'h8000, 16'h7FFF, `ALU_SLT);
        check_alu(16'h8000, 16'h7FFF, `ALU_SLTU);

        check_alu(16'hFFFF, 16'h0000, `ALU_SLT);
        check_alu(16'hFFFF, 16'h0000, `ALU_SLTU);

        check_alu(16'h1234, 16'h1234, `ALU_SLT);
        check_alu(16'h1234, 16'h1234, `ALU_SLTU);

        if (errors == errors_before)
            $display("T07-3: PASS");
        else
            $display("T07-3: FAIL");

        $display("T07-6: Invalid operation codes and X checking");

        errors_before = errors;

        // codes 10-15 must give y = 0
        for (i = 10; i <= 15; i = i + 1) begin
            check_alu(16'hABCD, 16'h1234, i);
            check_alu(16'hFFFF, 16'hFFFF, i);
            check_alu(16'h0000, 16'h0000, i);
        end

        if (errors == errors_before)
            $display("T07-6: PASS");
        else
            $display("T07-6: FAIL");

        // make test greps for this line
        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errors", errors);

        $finish;

    end

endmodule

`default_nettype wire
