TB     = sim/SoC_top_tb.v
SRC    = $(wildcard src/*.v) \
		 riscvproject.ip_user_files/ipstatic/simulation/dist_mem_gen_v8_0.v \
		 riscvproject.ip_user_files/ipstatic/simulation/blk_mem_gen_v8_4.v \
		 riscvproject.gen/sources_1/ip/ROM_D/sim/ROM_D.v \
		 riscvproject.gen/sources_1/ip/RAM_B/sim/RAM_B.v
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
