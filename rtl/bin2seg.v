`timescale 1ns/1ps

// bin2seg.v
//
// Small bonus combinational block: decodes the 2-bit current_floor value
// into a 7-segment display pattern, so the design demonstrates a classic
// combinational decoder alongside the FSM and counters. Segment order is
// {g,f,e,d,c,b,a}, active-high. Sized for the default 4-floor build
// (floors 0-3); extend the case statement if NUM_FLOORS is increased.

module bin2seg (
    input  wire [1:0] floor_in,
    output reg  [6:0] seg
);

    always @(*) begin
        case (floor_in)
            2'd0: seg = 7'b0111111; // 0
            2'd1: seg = 7'b0000110; // 1
            2'd2: seg = 7'b1011011; // 2
            2'd3: seg = 7'b1001111; // 3
            default: seg = 7'b0000000;
        endcase
    end

endmodule
