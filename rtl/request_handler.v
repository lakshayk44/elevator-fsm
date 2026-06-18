`timescale 1ns/1ps

// request_handler.v
//
// Latches a "pending stop" bit for every floor the moment its call button is
// pressed, and clears that bit once the elevator has serviced the floor.
// This is the project's main piece of pure sequential logic: each bit is an
// independent SR-style flip-flop driven by two mutually exclusive events.

module request_handler #(
    parameter NUM_FLOORS = 4
)(
    input  wire                  clk,
    input  wire                  rst,
    input  wire [NUM_FLOORS-1:0] floor_btn,   // one-cycle pulse per pressed button
    input  wire [NUM_FLOORS-1:0] clear_mask,  // one-hot, high while that floor is being serviced
    output reg  [NUM_FLOORS-1:0] requests
);

    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            requests <= {NUM_FLOORS{1'b0}};
        end else begin
            for (i = 0; i < NUM_FLOORS; i = i + 1) begin
                if (floor_btn[i])
                    requests[i] <= 1'b1;       // new call takes priority
                else if (clear_mask[i])
                    requests[i] <= 1'b0;       // serviced -> clear
                // else: hold current value
            end
        end
    end

endmodule
