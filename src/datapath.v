// Datapath of the 8-bit shift-and-add multiplier.
// Holds the operands, the partial product and the iteration counter.
// The control unit activates at most one of init, add and shift per cycle.

module datapath (
    input             clk,
    input             init,     // load the operands, clear product and counter
    input             add,      // add the shifted multiplicand to the product
    input             shift,    // move on to the next bit of b
    input      [7:0]  a, b,
    output reg [15:0] product,
    output            a_zero,
    output            b_zero,
    output            b0,       // current bit of b
    output            last      // all 8 bits have been processed
);

    reg [15:0] a_reg; // multiplicand, shifted left
    reg [7:0]  b_reg; // multiplier, shifted right
    reg [3:0]  count; // processed bits, 0 to 8

    always @(posedge clk)
        if (init) begin
            a_reg   <= {8'b0, a};
            b_reg   <= b;
            product <= 16'b0;
            count   <= 4'd0;
        end
        else if (add)
            product <= product + a_reg;
        else if (shift) begin
            a_reg <= a_reg << 1;
            b_reg <= b_reg >> 1;
            count <= count + 4'd1;
        end

    assign a_zero = (a_reg == 16'b0);
    assign b_zero = (b_reg == 8'b0);
    assign b0     = b_reg[0];
    assign last   = (count == 4'd8);

endmodule
