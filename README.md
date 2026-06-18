# Elevator FSM Controller

A synthesizable Verilog controller for an N-floor elevator, built as a
deliberate showcase of the three core digital-design building blocks in one
working system: a finite state machine, pure combinational logic, and
sequential (clocked) logic.

Default configuration is 4 floors, but every module is parameterized by
`NUM_FLOORS` and `FLOOR_BITS`, so it scales without restructuring the design.

## Why this design is more interesting than a generic elevator demo

Most elevator-FSM examples online just dispatch to the lowest pending floor
and stop wherever they're told. This one implements two small but real
pieces of elevator logic:

- **SCAN dispatch.** While idle, the elevator prefers to continue in its
  last direction of travel if a request still exists that way, and only
  reverses once there's nothing left ahead of it — the same idea used in
  disk-scheduling SCAN algorithms. This avoids needless zig-zagging between
  far-apart floors.
- **Path-aware stopping.** While moving, the FSM looks one floor ahead each
  cycle. If the floor it's about to enter has a pending call (or it's the
  top/bottom floor), it stops there — even if that floor wasn't the
  original target. A real elevator behaves this way; a naive "go to target,
  ignore everything else" FSM does not.

## State diagram

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> DOOR_OPEN: request at current floor
    IDLE --> MOVING_UP: pending request above
    IDLE --> MOVING_DOWN: pending request below
    MOVING_UP --> MOVING_UP: tick, no stop yet
    MOVING_UP --> DOOR_OPEN: tick, next floor has request or is top floor
    MOVING_DOWN --> MOVING_DOWN: tick, no stop yet
    MOVING_DOWN --> DOOR_OPEN: tick, next floor has request or is bottom floor
    DOOR_OPEN --> IDLE: door timer expires
```

## Module breakdown

| Module                | Type                   | Role                                                                   |
|------------------------|-------------------------|--------------------------------------------------------------------------|
| `elevator_fsm.v`       | FSM (Moore)              | Top-level controller; owns the state register and next-state logic       |
| `request_handler.v`    | Sequential               | Latches a call-button press per floor, clears it once serviced           |
| `direction_logic.v`    | Combinational            | Scans pending requests to find nearest call above/below current floor    |
| `move_timer.v`         | Sequential               | Models travel time between adjacent floors, pulses once per move         |
| `door_timer.v`         | Sequential               | Models door-open dwell time, pulses when it's time to close              |
| `floor_register.v`     | Sequential               | The car's position register, bounded to `[0, NUM_FLOORS-1]`              |
| `bin2seg.v`            | Combinational (bonus)    | Decodes current floor to a 7-segment display pattern                     |

## Repository layout

```
elevator-fsm/
├── rtl/                   All synthesizable design modules
├── sim/
│   └── tb_elevator.v       Testbench driving multiple realistic scenarios
├── Makefile                make sim / make wave / make clean
└── README.md
```

## Running the simulation

Requires [Icarus Verilog](http://iverilog.icarus.com/) (`iverilog`/`vvp`) and
optionally [GTKWave](http://gtkwave.sourceforge.net/) for waveform viewing.

```bash
# Ubuntu/Debian
sudo apt-get install iverilog gtkwave

# compile + run, prints a per-cycle trace to the terminal
make sim

# compile + run + open the waveform viewer
make wave
```

The included testbench drives a multi-stage scenario: a call from floor 0 to
floor 3, additional calls queued for floors 2 and 1 while the car is still
servicing floor 3 (forcing a direction reversal), and a late call for floor 0
to exercise the "request near the car's current position" path. Watching
`current_floor` and `door_open` in the trace (or in GTKWave) makes the SCAN
behavior and path-aware stopping easy to see directly.

## Possible extensions

- Separate up/down hall-call buttons instead of one combined per-floor
  request, for direction-aware dispatch.
- A second elevator car with shared dispatch logic (introduces arbitration,
  a natural follow-up topic after this project).
- Port to an FPGA dev board (e.g. Basys3): drive `seg` to a physical
  7-segment display and `floor_btn` from onboard push buttons/switches.
- A fire-alarm override state that forces the car to the ground floor and
  holds the doors open, regardless of pending requests.

## License

MIT — see [LICENSE](LICENSE).
