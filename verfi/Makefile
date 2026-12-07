all: compile sim wf rm

compile:
	@iverilog -f ../filelist/*.f -o simv

sim:
	@vvp simv

wf: 
	@gtkwave *.vcd

rm:
	@rm -rf *.vcd simv ../work/*
