SIM      = iverilog
VVP      = vvp
RTL_DIR  = rtl
SIM_DIR  = sim
TOP      = tb_elevator

SOURCES = $(RTL_DIR)/request_handler.v \
          $(RTL_DIR)/direction_logic.v \
          $(RTL_DIR)/move_timer.v \
          $(RTL_DIR)/door_timer.v \
          $(RTL_DIR)/floor_register.v \
          $(RTL_DIR)/bin2seg.v \
          $(RTL_DIR)/elevator_fsm.v \
          $(SIM_DIR)/tb_elevator.v

.PHONY: all sim wave clean

all: sim

$(TOP).vvp: $(SOURCES)
	$(SIM) -g2012 -Wall -o $(TOP).vvp $(SOURCES)

sim: $(TOP).vvp
	$(VVP) $(TOP).vvp

wave: sim
	gtkwave elevator.vcd &

clean:
	rm -f $(TOP).vvp elevator.vcd
