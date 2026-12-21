# Timing constraints for the Camputers Lynx 128 on the MiST family (MiST, SiDi, SiDi128).
# One file for every board: the board clock is CLOCK_27 or CLOCK_50. Derived from the
# Calypso port (teiram/calypso-ports, lynx128/lynx128.sdc).

set pll_base pll|altpll_component|auto_generated|pll1

if {[get_collection_size [get_ports -nowarn {CLOCK_27}]] > 0} {
	create_clock -name {CLOCK_27} -period 37.037 [get_ports {CLOCK_27}]
}
if {[get_collection_size [get_ports -nowarn {CLOCK_50}]] > 0} {
	create_clock -name {CLOCK_50} -period 20.000 [get_ports {CLOCK_50}]
}
create_clock -name {SPI_SCK} -period 41.666 -waveform { 20.8 41.666 } [get_ports {SPI_SCK}]

derive_pll_clocks
derive_clock_uncertainty

set clk_ram ${pll_base}|clk[0]
set clk_cap ${pll_base}|clk[1]
set clk_sys ${pll_base}|clk[2]

# SDRAM_CLK = clk_ram inverted by the DDIO register of the pin
create_generated_clock -name sdram_clk -source [get_pins $clk_ram] -invert [get_ports {SDRAM_CLK}]

set_clock_groups -asynchronous \
	-group [get_clocks {SPI_SCK}] \
	-group [get_clocks [list $clk_ram $clk_cap $clk_sys sdram_clk]]

# SPI of the io controller
set_input_delay -add_delay -clock_fall -clock [get_clocks {SPI_SCK}] 1.000 [get_ports {SPI_DI CONF_DATA0 SPI_SS2 SPI_SS3}]
set_output_delay -add_delay -clock_fall -clock [get_clocks {SPI_SCK}] 1.000 [get_ports {SPI_DO}]

# SDRAM reads: the chip launches DQ on a rising edge of SDRAM_CLK (tAC 6 ns at CL 2, tOH
# 2.5 ns); rtl/lynx_ram.sv takes it with clk_cap (clk_ram + 7.5 ns), on its first rising
# edge one period after the edge of the chip, and passes it to clk_ram on the next edge
set_input_delay -clock sdram_clk -max 6.0 [get_ports {SDRAM_DQ[*]}]
set_input_delay -clock sdram_clk -min 2.5 [get_ports {SDRAM_DQ[*]}]
set_multicycle_path -setup -end 2 -from [get_clocks sdram_clk] -to [get_clocks $clk_cap]
# Writes, address and commands: launched on clk_ram, taken by the chip half a period later
set_output_delay -clock sdram_clk -max  1.5 [get_ports {SDRAM_DQ[*] SDRAM_A[*] SDRAM_BA[*] SDRAM_DQM* SDRAM_n* SDRAM_CKE}]
set_output_delay -clock sdram_clk -min -0.8 [get_ports {SDRAM_DQ[*] SDRAM_A[*] SDRAM_BA[*] SDRAM_DQM* SDRAM_n* SDRAM_CKE}]

# From the Calypso port: the requests of the core are taken two clocks after they change,
# and what is read is used eight clocks later at least
set core [get_registers {lynx:lynx|*}]
set ram [get_registers {lynx_ram:lynx_ram|*}]
set_multicycle_path -from $core -to $ram -setup -end 2
set_multicycle_path -from $core -to $ram -hold -end 1
set ram_data [get_registers {lynx_ram:lynx_ram|cpu_dout[*] lynx_ram:lynx_ram|video_dout[*]}]
set_multicycle_path -from $ram_data -to [get_clocks $clk_sys] -setup -start 3
set_multicycle_path -from $ram_data -to [get_clocks $clk_sys] -hold -start 2

# Pins where timing does not matter
set_false_path -to [get_ports {VGA_* LED}]
set_false_path -to [get_ports -nowarn {I2S_* AUDIO_L AUDIO_R}]

set clk_hdmi $clk_sys

# HDMI (SiDi128, rtl/hdmi_sidi128.sv). HDMI_PCLK is clk_hdmi inverted by the
# DDIO register of the pin: the data leaves on the rising edge of clk_hdmi and
# the IT6613 takes it on the rising edge of HDMI_PCLK, half a cycle later
# (setup and hold about 1 ns; 1.5 ns of margin each way).
if {[get_collection_size [get_ports -nowarn {HDMI_PCLK}]] > 0} {
	create_generated_clock -name hdmi_pclk -source [get_pins $clk_hdmi] -invert [get_ports {HDMI_PCLK}]
	set_clock_groups -asynchronous -group [get_clocks {SPI_SCK}] -group [get_clocks [list $clk_hdmi hdmi_pclk]]
	set_output_delay -clock hdmi_pclk -max  1.5 [get_ports {HDMI_R[*] HDMI_G[*] HDMI_B[*] HDMI_HS HDMI_VS HDMI_DE}]
	set_output_delay -clock hdmi_pclk -min -1.5 [get_ports {HDMI_R[*] HDMI_G[*] HDMI_B[*] HDMI_HS HDMI_VS HDMI_DE}]
	set_false_path -to [get_ports {HDMI_RST HDMI_SDA HDMI_SCL HDMI_MCLK HDMI_BCK HDMI_LRCK HDMI_SDATA}]
	set_false_path -from [get_ports {HDMI_SDA HDMI_SCL}]
}
