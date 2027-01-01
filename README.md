# Camputers Lynx 128 for MiST, SiDi and SiDi128

[Versión en español](README_es.md)

The Camputers Lynx 128 of 1983, with 128 KB of RAM, the disk drive and the tape, for the
boards of the MiST family.

It is the Calypso port by Manuel Teira
([teiram/calypso-ports](https://github.com/teiram/calypso-ports/tree/master/lynx128),
version 0.1) of the core of Kyp ([Kyp069/lynx128](https://github.com/Kyp069/lynx128)), which
is a submodule that is **not modified**. The Poseidon has the original core of Kyp, so it is
not built here; the MiST and the SiDi only had the Lynx 48/96.

| | SiDi128 | MiST | SiDi |
|---|---|---|---|
| FPGA | 10CL120 | EP3C25 | EP4CE22 |
| Video | VGA 8 bits | VGA 6 bits | VGA 6 bits |
| Audio | I2S | sigma-delta | sigma-delta |
| HDMI | yes, with sound | – | – |

## HDMI (SiDi128)

The SiDi128 build also drives the HDMI connector (ITE IT6613 transmitter), with the sound,
always at 31 kHz (scandoubled), whatever the 15/31 kHz setting of the VGA output.

- The ARM of the board configures the transmitter over I2C 1 to 2 s after loading the core.
  The core waits in reset 2.5 s at power-on (not after the OSD reset), so that its first
  screen shows up on the TV.
- The HDMI output has a video pipeline of its own (`rtl/hdmi_sidi128.sv`) and the video
  timing (the 6845) has no reset, so the TV does not lose sync when the computer is reset.

## Status

Compiles and meets timing on the three boards (MiST with Quartus 13.1, the others with 17.0):

| | MiST | SiDi | SiDi128 |
|---|---|---|---|
| Logic elements | 10,733 (44 %) | 10,335 (46 %) | 11,405 (10 %) |
| M9K memory blocks | 10 of 66 | 11 of 66 | 16 of 432 |
| Worst setup / hold | 0.71 / 0.09 ns | 0.92 / 0.14 ns | 0.85 / 0.14 ns |

In simulation (`sim/run.sh`, with the ROM) the core with the SDRAM gives the same CPU
accesses and the same picture as the original, for a delay of the chip clock from 0 to 5 ns.
Not tested on the boards yet: reports are welcome. The `.rbf` files are in `releases/`.

## How to run

`LYNX128.ROM` must be in the root folder of the SD card or in the core's folder. It has
32 KB: the three ROMs of the Lynx 128 (8 KB each, in order) and the disk ROM (8 KB). The one
in `releases/` is the one of the Calypso port.

### Disks

*Load Disk* takes LDF images, which can be written: the ones of 200 KB have one side, the
ones of 800 KB two. Type `XROM` after each reset to start the disk system. Then, always with
`EXT` before the command:

| Command | |
|---|---|
| `EXT DIR` | files on the disk |
| `EXT LOAD "NAME"` | loads a BASIC program, then `RUN` |
| `EXT MLOAD "NAME"` | loads a machine code program |
| `EXT INFO "NAME"` | Type=B is BASIC, Type=M machine code |
| `EXT SAVE "NAME"` | saves the BASIC program |
| `EXT ERASE "NAME"` | deletes a file |
| `EXT FORMAT` | deletes everything on the disk |
| `EXT BOOT` | starts CP/M, with its disk |

Without `EXT` the commands are for the tape.

### Tapes

*Load Tape* takes TZX files. Type `TAPE 5`, the speed of most of them, then `LOAD "NAME"`,
or `MLOAD "NAME"` for machine code, and play the tape with *Play Tape* or Page Up. The
computer stops the motor when it does not need it. *Stop Tape* or Page Down goes back to the
start.

Most games are for the Lynx 48 and 96 and do not work on the 128, whose memory is different:
look for 128K in the name.

## Keys

| Key | Lynx |
|---|---|
| Scroll Lock | BREAK |
| Esc | ESC |
| Caps Lock | SHIFT LOCK |
| F9 | reset |
| Page Up | plays the tape |
| Page Down | stops the tape |

## OSD

| Option | Notes |
|---|---|
| Load Disk | `.LDF` |
| Load Tape | `.TZX` |
| Play Tape, Stop Tape | |
| Tape Sound | hears the tape |
| Scanlines | |
| Swap Joysticks | |
| Reset | |

The LED lights while the ROM loads, the SD card is in use or the tape plays.

## Changes from the Calypso port

- Board top (`rtl/lynx128_mist_top.sv`) for the three boards, chosen with a macro in each
  `.qsf`: 27 or 50 MHz clock, 6 or 8 bit VGA, sigma-delta or I2S audio, HDMI.
- Clocks of 96 and 48 MHz, exact from 27 MHz (32/9) and from 50 MHz (48/25).
- SDRAM (`rtl/lynx_ram.sv`): `SDRAM_CLK` is the 96 MHz clock inverted in the DDIO register of
  the pin (on Calypso it is a PLL output 2 ns earlier). The data of the chip is taken with a
  clock 7.5 ns after the one of the controller and passes to it on the next edge, so the
  controller keeps the timing of the Calypso one. `sim/run.sh` runs the core with the SDRAM
  model against the original with a memory for each bank (`DCK` is the delay of the chip
  clock).
- Without the audio input for the tape: these boards have none, the tape comes from the file.
- Safe writes to the SD card (`rtl/user_io_sd.v`, `rtl/sd_guard.sv`): no write goes to a drive without an image, and if you change the disk
  while something is being written, the rest does not go to the new one. The order ends with an error, but the
  program can go on with others: better not to change the disk while it works.
  The disk and the tape also take turns for the card, so a write no longer can take the block of the tape.

## Building

```
git clone --recursive https://github.com/rwmist-devel/Lynx128_MiST.git
```

Each board has its project in `boards/<board>/` (`lynx128_<board>.qpf`): Quartus II 13.1 for
the MiST (the last one with Cyclone III) and Quartus Prime Lite 17.0 for the others. The PLLs
and the `.qsf` files are generated by `tools/mkboards.py` (it also makes a Poseidon project,
which is deleted):

```
python3 tools/mkboards.py . lynx128 lynx128_mist_top lynx128.sdc "48/25" "48/25@7500" "24/25"
```

The timing constraints are common to every board (`boards/lynx128.sdc`). GitHub Actions
(`.github/workflows/build.yml`) compiles the three boards and keeps the `.rbf` files as an
artifact; a `v*` tag also creates a release.

## Credits

- **Kyp (Kyp069)**: the Lynx 128 core.
- **Manuel Teira (teiram)**: the Calypso port, with the memory in the SDRAM.
- **Daniel Wallner and others**: the T80.
- **mist-devel**: mist-modules and the MiST firmware.

## Thanks

- To the **[Retro-Wiki](https://www.retrowiki.es) FPGA-dev Team**.
- To **Ron (RetroCripta)**, for his ideas and for testing the builds.

## AI assistance and resources

Parts of this port were developed with the assistance of Claude (Anthropic): code,
simulation and documentation. Access was provided by
[Advanced Computer Trading, S.L.](https://www.actsl.com), which authorised its publication.
Design decisions, integration, hardware testing and the final review were done by the author.

## License

This program is free software: you can redistribute it and/or modify it under the terms of
the GNU General Public License as published by the Free Software Foundation, either version
3 of the License, or (at your option) any later version. See [LICENSE](LICENSE).

Version 3 is needed because the mist-modules files are GPL v3 or later. The core of Kyp keeps
its own license (see its LICENSE file); the top of the Calypso port is GPL v2 or later and its
other files have no notice (calypso-ports has no LICENSE file). The ROM in `releases/`
belongs to its owners.

## Disclaimer

This project is provided "as is", without warranty of any kind. In no event shall the
authors be liable for any damage arising from its use; use it at your own risk.

---

Port by Shaeon (Carlos Palmero).
