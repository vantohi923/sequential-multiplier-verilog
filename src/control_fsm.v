// Control unit of the 8-bit shift-and-add multiplier.
// Moore state machine with one-hot encoding: state Si is active when y[i] = 1.

module control_fsm (
    input  clk,
    input  reset,    // synchronous, active high
    input  start,
    input  a_zero,
    input  b_zero,
    input  b0,
    input  last,
    output init,
    output add,
    output shift,
    output done
);

    reg  [9:0] y;      // current state
    wire [9:0] y_next; // next state

    always @(posedge clk)
        if (reset)
            y <= 10'b00_0000_0001;
        else
            y <= y_next;

    // Each equation lists the ways to enter (or stay in) that state
    assign y_next[0] = (y[0] | y[9]) & ~start;            // idle
    assign y_next[1] = y[0] & start;                      // load operands
    assign y_next[2] = y[1];                              // is a = 0?
    assign y_next[3] = y[2] & ~a_zero;                    // is b = 0?
    assign y_next[4] = (y[3] & ~b_zero) | (y[7] & ~last); // is the current bit 1?
    assign y_next[5] = y[4] & b0;                         // add
    assign y_next[6] = (y[4] & ~b0) | y[5];               // shift
    assign y_next[7] = y[6];                              // was it the last bit?
    assign y_next[8] = (y[2] & a_zero) | (y[3] & b_zero)
                     | (y[7] & last);                     // result ready
    assign y_next[9] = y[8] | (y[9] & start);             // wait for start = 0

    // Outputs depend only on the current state
    assign init  = y[1];
    assign add   = y[5];
    assign shift = y[6];
    assign done  = y[8] | y[9];

endmodule
