TOP    = top
TB     = tb/tb_top.v
SRC    = $(wildcard src/*.v)
VVP    = sim/sim.vvp
WAVE   = sim/wave.vcd

sim: $(SRC) $(TB)
	iverilog -g2012 -o $(VVP) $(TB) $(SRC)
	vvp $(VVP)

wave: sim
	gtkwave $(WAVE) &

clean:
	rm -f $(VVP) $(WAVE)

.PHONY: sim wave clean
