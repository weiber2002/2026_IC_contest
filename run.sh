#  ######################## RTL Simulation ########################
for ri in $(seq 2 15); do
    echo "=================================================="
    echo "Compiling and running RI = ${ri}"
    echo "=================================================="
    iverilog -g2012 -o a.out sqrt.v div.v REFRACT.v tb.v -DRI=${ri}
    vvp a.out
done
# ########################  Synthesis ############################
LIB=/home/weiber/pdk/NanGate45-Synopsys-Enablement/NanGate45/lib/NangateOpenCellLibrary_typical.lib

yosys -p "
  read_verilog -sv sqrt.v div.v REFRACT.v;
  hierarchy -top REFRACT;
  proc; opt; fsm; opt; memory; opt;
  techmap; opt;
  dfflibmap -liberty $LIB;
  abc       -fast -liberty $LIB;
  stat      -liberty $LIB;
  write_verilog -noattr mapped.v
" | tee ./result/area.log

###################### CLEAN #############################
rm -f mapped.v
rm -f a.out