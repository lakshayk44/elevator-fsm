`timescale 1ns/1ps

// door_timer.v
//
// Same idea as move_timer but governs how long the doors stay open at a
// floor before the FSM is allowed to move on. Kept as a separate module
// (rather than reusing move_timer with different parameters) since in a
// real design door dwell time and travel time are configured and possibly
// changed independently.

module door_timer #(
    parameter DOOR_CYCLES = 8
)(
    input  wire clk,
    input  wire rst,
    input  wire enable,
    output reg  timeout
);

    localparam CNT_W = $clog2(DOOR_CYCLES + 1);
    reg [CNT_W-1:0] count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count   <= {CNT_W{1'b0}};
            timeout <= 1'b0;
        end else if (!enable) begin
            count   <= {CNT_W{1'b0}};
            timeout <= 1'b0;
        end else if (count == DOOR_CYCLES - 1) begin
            count   <= {CNT_W{1'b0}};
            timeout <= 1'b1;
        end else begin
            count   <= count + 1'b1;
            timeout <= 1'b0;
        end
    end

endmodule
