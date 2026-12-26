// Self-checking testbench for multiplier.
// Checks the product and the exact latency for all 65 536 pairs of operands,
// then the start/done handshake and a reset during a multiplication.
// Run with +wave to save the first multiplication (11 x 13) to wave.vcd.

`timescale 1ns/1ps

module multiplier_tb;

    reg         clk = 1'b0;
    reg         reset = 1'b1;
    reg         start = 1'b0;
    reg  [7:0]  a = 8'd0, b = 8'd0;
    wire [15:0] product;
    wire        done;

    integer i, j, cycles;
    integer min_cycles, max_cycles;

    multiplier dut (
        .clk(clk), .reset(reset), .start(start),
        .a(a), .b(b), .product(product), .done(done)
    );

    always #5 clk = ~clk; // 100 MHz

    // $stop makes "vvp -N" exit with an error code
    task fail(input [8*24-1:0] reason);
        begin
            $display("FAILED: %0s (a=%0d b=%0d product=%0d cycles=%0d)",
                     reason, a, b, product, cycles);
            $stop;
        end
    endtask

    // Clock cycles from accepting start until done rises
    function integer expected_cycles(input [7:0] x, y);
        if (x == 0)
            expected_cycles = 2;
        else if (y == 0)
            expected_cycles = 3;
        else // 3 cycles per bit, plus 1 for every bit of b that is 1
            expected_cycles = 27 + y[0] + y[1] + y[2] + y[3]
                                 + y[4] + y[5] + y[6] + y[7];
    endfunction

    // Inputs change on the falling edge, away from the active edge
    task multiply(input [7:0] x, y);
        begin
            a = x;
            b = y;
            start = 1'b1;
            cycles = 0;
            @(negedge clk);
            while (!done && cycles < 100) begin
                @(negedge clk);
                cycles = cycles + 1;
            end
            if (!done)                           fail("timeout");
            if (product !== x * y)               fail("wrong product");
            if (cycles !== expected_cycles(x, y)) fail("wrong latency");
        end
    endtask

    task release_start;
        begin
            start = 1'b0;
            repeat (2) @(negedge clk);
            if (done !== 1'b0) fail("done did not clear");
        end
    endtask

    // Exactly one state bit must be active at any time after reset
    always @(negedge clk)
        if (!reset && (dut.control.y == 0 ||
                       (dut.control.y & (dut.control.y - 10'd1)) != 0))
            fail("state is not one-hot");

    initial begin
        cycles = 0;
        if ($test$plusargs("wave")) begin
            $dumpfile("wave.vcd");
            $dumpvars(0, multiplier_tb);
        end

        repeat (2) @(negedge clk);
        reset = 1'b0;
        @(negedge clk);
        if (done !== 1'b0) fail("done active after reset");

        // Worked example shown in the README
        multiply(8'd11, 8'd13);
        release_start;
        $dumpoff;

        // Every pair of operands
        min_cycles = 1000;
        max_cycles = 0;
        for (i = 0; i < 256; i = i + 1)
            for (j = 0; j < 256; j = j + 1) begin
                multiply(i[7:0], j[7:0]);
                if (cycles < min_cycles) min_cycles = cycles;
                if (cycles > max_cycles) max_cycles = cycles;
                release_start;
            end
        $display("65536 products checked, latency %0d to %0d cycles",
                 min_cycles, max_cycles);

        // Holding start keeps the result and does not start again
        multiply(8'd200, 8'd100);
        repeat (50) begin
            @(negedge clk);
            if (!done || product !== 16'd20000) fail("result not held");
        end
        release_start;

        // Reset during a multiplication, then a normal one
        a = 8'd255;
        b = 8'd255;
        start = 1'b1;
        repeat (10) @(negedge clk);
        reset = 1'b1;
        start = 1'b0;
        @(negedge clk);
        reset = 1'b0;
        repeat (50) begin
            @(negedge clk);
            if (done !== 1'b0) fail("reset did not abort");
        end
        multiply(8'd255, 8'd255);
        release_start;

        $display("All tests passed");
        $finish;
    end

endmodule
