// 8-bit sequential multiplier (top module): product = a * b, unsigned.
// Set a and b, then raise start. The product is valid while done is 1.
// Lower start to return to idle before the next multiplication.

module multiplier (
    input         clk,
    input         reset,   // synchronous, active high
    input         start,
    input  [7:0]  a, b,    // sampled on the clock edge after start is accepted
    output [15:0] product,
    output        done
);

    wire init, add, shift;         // commands: control -> datapath
    wire a_zero, b_zero, b0, last; // status:   datapath -> control

    control_fsm control (
        .clk(clk), .reset(reset), .start(start),
        .a_zero(a_zero), .b_zero(b_zero), .b0(b0), .last(last),
        .init(init), .add(add), .shift(shift), .done(done)
    );

    datapath data (
        .clk(clk), .init(init), .add(add), .shift(shift),
        .a(a), .b(b), .product(product),
        .a_zero(a_zero), .b_zero(b_zero), .b0(b0), .last(last)
    );

endmodule
