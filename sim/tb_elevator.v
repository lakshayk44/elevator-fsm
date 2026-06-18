`timescale 1ns/1ps

module tb_elevator;

    parameter NUM_FLOORS  = 4;
    parameter FLOOR_BITS  = 2;
    parameter MOVE_CYCLES = 5;
    parameter DOOR_CYCLES = 8;

    reg                     clk;
    reg                     rst;
    reg  [NUM_FLOORS-1:0]   floor_btn;

    wire [FLOOR_BITS-1:0]   current_floor;
    wire                    door_open;
    wire                    moving_up;
    wire                    moving_down;
    wire [6:0]              seg;

    elevator_fsm #(
        .NUM_FLOORS  (NUM_FLOORS),
        .FLOOR_BITS  (FLOOR_BITS),
        .MOVE_CYCLES (MOVE_CYCLES),
        .DOOR_CYCLES (DOOR_CYCLES)
    ) dut (
        .clk           (clk),
        .rst           (rst),
        .floor_btn     (floor_btn),
        .current_floor (current_floor),
        .door_open     (door_open),
        .moving_up     (moving_up),
        .moving_down   (moving_down),
        .seg           (seg)
    );

    always #5 clk = ~clk;

    // Asserts the button strictly between two posedges (negedge-aligned) so
    // it is unambiguously stable and visible at the next posedge sample -
    // avoiding a same-instant race with the request_handler flip-flops.
    task press(input integer floor_idx);
        begin
            @(negedge clk);
            floor_btn[floor_idx] = 1'b1;
            @(negedge clk);
            floor_btn[floor_idx] = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("elevator.vcd");
        $dumpvars(0, tb_elevator);

        clk       = 0;
        rst       = 1;
        floor_btn = {NUM_FLOORS{1'b0}};
        #12 rst = 0;

        // Scenario 1: idle at floor 0, call to floor 3.
        // Expect: MOVING_UP all the way to floor 3, then DOOR_OPEN.
        #10 press(3);

        // Scenario 2: while still servicing, queue a call for floor 1
        // (opposite direction from where we'll end up) AND floor 2
        // (same direction as floor 3 was). With SCAN dispatch the car
        // should pick up floor 2 only if requested before passing it;
        // here we request after arrival at 3, so it should reverse,
        // pass floor 2 stop on the way down only if requested again.
        #150 press(2);
        #80  press(1);

        // Scenario 3: request the floor the car is currently sitting at
        // (should immediately produce request_here -> DOOR_OPEN with no movement)
        #250 press(0);

        #300 $finish;
    end

    always @(posedge clk) begin
        $display("t=%0t floor=%0d door=%0b up=%0b down=%0b seg=%07b",
                  $time, current_floor, door_open, moving_up, moving_down, seg);
    end

endmodule
