`default_nettype none
`timescale 1ns/1ps
`include "rv16_defs.vh"

module tb_shifter;

    reg [15:0] x;
    reg [3:0] shamt;
    reg right, arith;
    wire [15:0] y;

    integer errors;
    integer errors_before;
    integer i, j;
    integer seed;

    reg [15:0] expected_y;
    reg [15:0] patterns [0:19];

    shifter dut (
        .x(x),
        .shamt(shamt),
        .right(right),
        .arith(arith),
        .y(y)
    );

    // reference shift with operators, then compare
    task check_shift;
        input [15:0] value;
        input [3:0] amount;
        input direction;
        input arithmetic;
        begin
            if (direction == 1'b0)
                expected_y = value << amount;
            else if (arithmetic == 1'b0)
                expected_y = value >> amount;
            else
                expected_y = $signed(value) >>> amount;

            x = value;
            shamt = amount;
            right = direction;
            arith = arithmetic;
            #1;

            if ((y !== expected_y) || ((^y) === 1'bx)) begin 
                errors = errors + 1;
                // only print the first few
                if (errors <= 20)
                    $display("SHIFTER ERROR: x=%h shamt=%d right=%b arith=%b y=%h expected=%h", value, amount, direction, arithmetic, y, expected_y);
            end
        end
    endtask

    initial begin
        errors = 0;
        seed = 32'h87654321;   // fixed so reruns match

        $dumpfile("tb_shifter.vcd");
        $dumpvars(0, tb_shifter);

        // start from known values
        x = 0;
        shamt = 0;
        right = 0;
        arith = 0;
        #2;

        $display("T07-4: Random shifter tests");

        errors_before = errors;

        // random values
        for (i = 0; i < 4096; i = i + 1) begin
            x = $random(seed);
            for (j = 0; j < 16; j = j + 1) begin
                check_shift(x, j, 1'b0, 1'b0); // SLL
                check_shift(x, j, 1'b1, 1'b0); // SRL
                check_shift(x, j, 1'b1, 1'b1); // SRA
            end
        end

        if (errors == errors_before)
            $display("T07-4 Random: PASS");
        else
            $display("T07-4 Random: FAIL");

        // special patterns
        patterns[0] = 16'h0000;
        patterns[1] = 16'hFFFF;
        patterns[2] = 16'hAAAA;
        patterns[3] = 16'h5555;

        // one-hot patterns
        for (i = 0; i < 16; i = i + 1)
            patterns[i+4] = (16'h0001 << i);

        $display("T07-4: Special bit pattern tests");

        errors_before = errors;

        for (i = 0; i < 20; i = i + 1) begin
            for (j = 0; j < 16; j = j + 1) begin
                check_shift(patterns[i], j, 1'b0, 1'b0);
                check_shift(patterns[i], j, 1'b1, 1'b0);
                check_shift(patterns[i], j, 1'b1, 1'b1);
            end
        end

        if (errors == errors_before)
            $display("T07-4 Patterns: PASS");
        else
            $display("T07-4 Patterns: FAIL");

        $display("T07-5: SRA and SRL shift-by-15 cases");

        errors_before = errors;

        // shift by 15 edge case, SRA fills sign bit
        check_shift(16'h8000, 4'd15, 1'b1, 1'b1);
        check_shift(16'h8001, 4'd15, 1'b1, 1'b1);
        check_shift(16'hFFFF, 4'd15, 1'b1, 1'b1);
        check_shift(16'h8000, 4'd15, 1'b1, 1'b0);

        if (errors == errors_before)
            $display("T07-5: PASS");
        else
            $display("T07-5: FAIL");

        // make test greps for this line
        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errors", errors);

        $finish;
    end

endmodule

`default_nettype wire
