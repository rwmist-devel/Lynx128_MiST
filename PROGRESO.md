# Progreso: Camputers Lynx 128 para MiST, SiDi y SiDi128

Organización: rwmist-devel. Origen: teiram/calypso-ports (commit 6422a69, 21/12/2026),
lynx128 v0.1; submódulos lynx128@55ecc58 (Kyp069), T80@f7f776b (teiram),
mist-modules@d239442.

## Comprobado antes de portar (21/12/2026)
- Poseidon: tiene el lynx128 original de Kyp, no se compila aquí.
- MiST/SiDi: solo el Lynx 48/96 (Camputers_Lynx de SiDi-FPGA).

## Hecho (21/12/2026)
- Top rtl/lynx128_mist_top.sv desde lynx128_calypso.sv: CLOCK_27/50, LED único, VGA 6/8 bits,
  sigma-delta o I2S, HDMI en SiDi128 (doblado, clk_sys 48 MHz, ce_divider 3, DE desde el blank
  del CRTC: HBlank=blank, VBlank=0), SPI_SS4 a 1, SDRAM_A[12]=0, TAPE_SOUND=1 (reposo, como
  UART_RX en Calypso sin entrada de audio).
- PLL: 96 / 96 @7,5 ns / 48 MHz; 48/25 desde 50, 32/9 desde 27 (exacto).
- lynx_ram: SDRAM_CLK invertido (altddio en el top), dq_cap con clk_cap y dq_r <= dq_cap:
  misma latencia que Calypso. sim/tb.sv con DCK (reloj del chip = clk96 invertido + DCK) y
  cap = clk96 + 7,5 ns. Con la ROM, 120 ms: 0 diferencias de CPU, vídeo y SDRAM frente al
  original con DCK = 1 y 3 ns.
- Workflow sin Poseidon; mkboards genera boards/poseidon y se borra.
- Simulación con DCK 0 y 5 ns (30 ms): también 0 diferencias.
- Compila y cumple en las 3 placas: MiST 10.600 LE, setup 0,95 / hold 0,11 ns; SiDi 10.159
  LE, 0,77 / 0,14; SiDi128 11.281 LE, 0,96 / 0,13. RBF 20261221. Avisos críticos 18010 de
  lynx.v (irq con preset asíncrono e inicio a 0), del core original.

## Pendiente
- Pruebas en placa (SDRAM a 96 MHz, disco, cinta, HDMI).

## 31/12/2026: refresco de la SDRAM
- Refresco de la SDRAM: 72 turnos en vez de 120 (rtl/lynx_ram.sv). Era el de la Calypso (4096 filas) y los
  chips de estas placas tienen 8192.
- Simulado: un refresco como mucho cada 6,33 us (antes 10,33, con un límite de 7,81). CPU, vídeo e imagen siguen iguales al original.
- Compilación (31/12, Quartus 17.0.2; MiST con 13.1.4):

| | MiST | SiDi | SiDi128 |
|---|---|---|---|
| Elementos lógicos | 10.553 (43 %) | 10.180 (46 %) | 11.262 (9 %) |
| Bloques de memoria M9K | 10 de 66 | 11 de 66 | 16 de 432 |
| Peor setup / hold | 0,76 / 0,11 ns | 0,78 / 0,14 ns | 0,93 / 0,14 ns |
