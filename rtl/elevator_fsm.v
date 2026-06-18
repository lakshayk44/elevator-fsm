`timescale 1ns/1ps

// elevator_fsm.v
//
// Top-level 4-state Moore FSM for an N-floor elevator controller.
//
// States
//   IDLE         - stationary, doors closed, waiting for a request
//   MOVING_UP    - travelling upward one floor at a time
//   MOVING_DOWN  - travelling downward one floor at a time
//   DOOR_OPEN    - stopped at a floor, doors open, request for this floor cleared
//
// Dispatch policy: SCAN (the same idea as the OS disk-scheduling algorithm).
// While idle, the elevator prefers to continue in its last travel direction
// if there is still a pending request that way; only when there is nothing
// left in that direction does it reverse. This avoids the naive "always
// answer the lowest-numbered pending floor" behaviour, which would make the
// car zig-zag unnecessarily.
//
// Stop policy: while moving, the FSM checks the floor it is *about to enter*
// (one-cycle lookahead) - if that floor has a pending request, or it's the
// top/bottom floor, the car stops there. This means the elevator will stop
// at any floor with a pending call along its current path, not just the
// floor that originally triggered the move - matching real elevator behaviour.

module elevator_fsm #(
    parameter NUM_FLOORS  = 4,
    parameter FLOOR_BITS  = 2,
    parameter MOVE_CYCLES = 5,
    parameter DOOR_CYCLES = 8
)(
    input  wire                  clk,
    input  wire                  rst,
    input  wire [NUM_FLOORS-1:0] floor_btn,

    output wire [FLOOR_BITS-1:0] current_floor,
    output wire                  door_open,
    output wire                  moving_up,
    output wire                  moving_down,
    output wire [6:0]            seg
);

    // ---------------------------------------------------------------
    // State encoding
    // ---------------------------------------------------------------
    localparam S_IDLE        = 2'd0;
    localparam S_MOVING_UP   = 2'd1;
    localparam S_MOVING_DOWN = 2'd2;
    localparam S_DOOR_OPEN   = 2'd3;

    localparam DIR_UP   = 1'b0;
    localparam DIR_DOWN = 1'b1;

    reg [1:0] state, next_state;
    reg       last_dir;

    // ---------------------------------------------------------------
    // Submodule wiring
    // ---------------------------------------------------------------
    wire [NUM_FLOORS-1:0] requests;
    wire [NUM_FLOORS-1:0] clear_mask;
    wire                  request_here, found_up, found_down;
    wire [FLOOR_BITS-1:0] nearest_up, nearest_down;
    wire                  move_tick, door_timeout;

    // One-hot clear pulse for whichever floor the doors are open at.
    assign clear_mask = (state == S_DOOR_OPEN)
                         ? ({{(NUM_FLOORS-1){1'b0}}, 1'b1} << current_floor)
                         : {NUM_FLOORS{1'b0}};

    request_handler #(.NUM_FLOORS(NUM_FLOORS)) u_requests (
        .clk        (clk),
        .rst        (rst),
        .floor_btn  (floor_btn),
        .clear_mask (clear_mask),
        .requests   (requests)
    );

    direction_logic #(.NUM_FLOORS(NUM_FLOORS), .FLOOR_BITS(FLOOR_BITS)) u_dir (
        .requests      (requests),
        .current_floor (current_floor),
        .request_here  (request_here),
        .found_up      (found_up),
        .nearest_up    (nearest_up),
        .found_down    (found_down),
        .nearest_down  (nearest_down)
    );

    move_timer #(.MOVE_CYCLES(MOVE_CYCLES)) u_move_timer (
        .clk    (clk),
        .rst    (rst),
        .enable (state == S_MOVING_UP || state == S_MOVING_DOWN),
        .tick   (move_tick)
    );

    door_timer #(.DOOR_CYCLES(DOOR_CYCLES)) u_door_timer (
        .clk     (clk),
        .rst     (rst),
        .enable  (state == S_DOOR_OPEN),
        .timeout (door_timeout)
    );

    floor_register #(.NUM_FLOORS(NUM_FLOORS), .FLOOR_BITS(FLOOR_BITS)) u_floor_reg (
        .clk            (clk),
        .rst            (rst),
        .move_up_tick   (move_tick && state == S_MOVING_UP),
        .move_down_tick (move_tick && state == S_MOVING_DOWN),
        .current_floor  (current_floor)
    );

    bin2seg u_seg (
        .floor_in (current_floor),
        .seg      (seg)
    );

    // ---------------------------------------------------------------
    // One-cycle lookahead at the floor about to be entered
    // ---------------------------------------------------------------
    wire [FLOOR_BITS-1:0] next_floor_up   = current_floor + 1'b1;
    wire [FLOOR_BITS-1:0] next_floor_down = current_floor - 1'b1;
    wire                  request_next_up   = requests[next_floor_up];
    wire                  request_next_down = requests[next_floor_down];

    // ---------------------------------------------------------------
    // Next-state logic (combinational)
    // ---------------------------------------------------------------
    always @(*) begin
        next_state = state;

        case (state)
            S_IDLE: begin
                if (request_here)
                    next_state = S_DOOR_OPEN;
                else if (last_dir == DIR_UP && found_up)
                    next_state = S_MOVING_UP;
                else if (last_dir == DIR_UP && !found_up && found_down)
                    next_state = S_MOVING_DOWN;
                else if (last_dir == DIR_DOWN && found_down)
                    next_state = S_MOVING_DOWN;
                else if (last_dir == DIR_DOWN && !found_down && found_up)
                    next_state = S_MOVING_UP;
                else if (found_up)
                    next_state = S_MOVING_UP;
                else if (found_down)
                    next_state = S_MOVING_DOWN;
                // else: nothing pending, stay IDLE
            end

            S_MOVING_UP: begin
                if (move_tick) begin
                    if (request_next_up || (next_floor_up == NUM_FLOORS - 1))
                        next_state = S_DOOR_OPEN;
                end
            end

            S_MOVING_DOWN: begin
                if (move_tick) begin
                    if (request_next_down || (next_floor_down == 0))
                        next_state = S_DOOR_OPEN;
                end
            end

            S_DOOR_OPEN: begin
                if (door_timeout)
                    next_state = S_IDLE;
            end

            default: next_state = S_IDLE;
        endcase
    end

    // ---------------------------------------------------------------
    // State register
    // ---------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S_IDLE;
        else
            state <= next_state;
    end

    // ---------------------------------------------------------------
    // Last-direction register, used for SCAN tie-breaking in S_IDLE
    // ---------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst)
            last_dir <= DIR_UP;
        else if (state == S_MOVING_UP)
            last_dir <= DIR_UP;
        else if (state == S_MOVING_DOWN)
            last_dir <= DIR_DOWN;
    end

    // ---------------------------------------------------------------
    // Output decode (Moore outputs - depend only on state)
    // ---------------------------------------------------------------
    assign door_open   = (state == S_DOOR_OPEN);
    assign moving_up   = (state == S_MOVING_UP);
    assign moving_down = (state == S_MOVING_DOWN);

endmodule
