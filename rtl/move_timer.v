`timescale 1ns/1ps

// move_timer.v
//
// Simple sequential counter that models the physical time it takes the car
// to travel between two adjacent floors. While `enable` is high it counts
// up to MOVE_CYCLES and pulses `tick` for one cycle, then restarts.
// Disabling the timer (elevator not moving) resets the count, so every
// floor-to-floor move always takes the full, consistent amount of time.

module move_timer #(
    parameter MOVE_CYCLES = 5
)(
    input  wire clk,
    input  wire rst,
    input  wire enable,
    output reg  tick
);

    localparam CNT_W = $clog2(MOVE_CYCLES + 1);
    reg [CNT_W-1:0] count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= {CNT_W{1'b0}};
            tick  <= 1'b0;
        end else if (!enable) begin
            count <= {CNT_W{1'b0}};
            tick  <= 1'b0;
        end else if (count == MOVE_CYCLES - 1) begin
            count <= {CNT_W{1'b0}};
            tick  <= 1'b1;
        end else begin
            count <= count + 1'b1;
            tick  <= 1'b0;
        end
    end

endmodule
