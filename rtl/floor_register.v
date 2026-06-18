`timescale 1ns/1ps

// floor_register.v
//
// The car's position, expressed in floor units. It only moves on an
// explicit tick from move_timer, gated to the correct direction by the
// FSM, and it can never run past the top or bottom floor.

module floor_register #(
    parameter NUM_FLOORS = 4,
    parameter FLOOR_BITS = 2
)(
    input  wire                  clk,
    input  wire                  rst,
    input  wire                  move_up_tick,
    input  wire                  move_down_tick,
    output reg  [FLOOR_BITS-1:0] current_floor
);

    always @(posedge clk or posedge rst) begin
        if (rst)
            current_floor <= {FLOOR_BITS{1'b0}};
        else if (move_up_tick && current_floor < NUM_FLOORS - 1)
            current_floor <= current_floor + 1'b1;
        else if (move_down_tick && current_floor > 0)
            current_floor <= current_floor - 1'b1;
    end

endmodule
