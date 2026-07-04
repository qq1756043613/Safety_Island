wvCreateWindow
wvOpenFile safety_island.fsdb
wvSetPosition 0
wvAddSignal -win $_nWave2 "top_tb.clk"
wvAddSignal -win $_nWave2 "top_tb.rst_n"
wvAddSignal -win $_nWave2 "top_tb.status_if.fault_detect"
wvAddSignal -win $_nWave2 "top_tb.status_if.safety_island_fault_detect"
wvAddSignal -win $_nWave2 "top_tb.status_if.safety_island_latent_fault_detect"
wvAddSignal -win $_nWave2 "top_tb.dut.scan_start"
wvAddSignal -win $_nWave2 "top_tb.dut.processor_or_result"
wvAddSignal -win $_nWave2 "top_tb.dut.timeout_fault"
wvAddSignal -win $_nWave2 "top_tb.dut.response_fault"
wvAddSignal -win $_nWave2 "top_tb.dut.parity_fault"
wvZoomAll
