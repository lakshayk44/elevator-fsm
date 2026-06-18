`timescale 1ns/1ps

// direction_logic.v
//
// Pure combinational logic - no clock, no registers. Given the current
// floor and the vector of pending requests, it answers three questions:
//   1. Is there a pending request AT this floor?
//   2. Is there any pending request ABOVE this floor, and if so, the nearest one?
//   3. Is there any pending request BELOW this floor, and if so, the nearest one?
//
// The FSM uses these answers to decide whether to keep moving in its current
// direction, reverse, or go idle (this is what implements SCAN-style
// elevator dispatch instead of naive "always go to the lowest pending floor").

module direction_logic #(
    parameter NUM_FLOORS = 4,
    parameter FLOOR_BITS = 2          // must be >= ceil(log2(NUM_FLOORS))
)(
    input  wire [NUM_FLOORS-1:0] requests,
    input  wire [FLOOR_BITS-1:0] current_floor,

    output wire                  request_here,
    output wire                  found_up,
    output wire [FLOOR_BITS-1:0] nearest_up,
    output wire                  found_down,
    output wire [FLOOR_BITS-1:0] nearest_down
);

    integer i;
    reg                  up_found_r,   down_found_r;
    reg [FLOOR_BITS-1:0] up_floor_r,   down_floor_r;

    // Scan from the top down to current_floor+1. Because later iterations
    // (lower i) overwrite earlier ones, whatever value survives is the
    // SMALLEST i above current_floor with a pending request - i.e. nearest.
    always @(*) begin
        up_found_r = 1'b0;
        up_floor_r = {FLOOR_BITS{1'b0}};
        for (i = NUM_FLOORS - 1; i > current_floor; i = i - 1) begin
            if (requests[i]) begin
                up_found_r = 1'b1;
                up_floor_r = i[FLOOR_BITS-1:0];
            end
        end
    end

    // Scan from 0 up to current_floor-1. The last overwrite that sticks is
    // the LARGEST i below current_floor with a pending request - nearest below.
    always @(*) begin
        down_found_r = 1'b0;
        down_floor_r = {FLOOR_BITS{1'b0}};
        for (i = 0; i < current_floor; i = i + 1) begin
            if (requests[i]) begin
                down_found_r = 1'b1;
                down_floor_r = i[FLOOR_BITS-1:0];
            end
        end
    end

    assign request_here = requests[current_floor];
    assign found_up      = up_found_r;
    assign nearest_up    = up_floor_r;
    assign found_down    = down_found_r;
    assign nearest_down  = down_floor_r;

endmodule
