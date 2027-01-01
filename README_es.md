# Camputers Lynx 128 para MiST, SiDi y SiDi128

[English version](README.md)

El Camputers Lynx 128 de 1983, con 128 KB de RAM, la disquetera y la cinta, para las placas
de la familia MiST.

Es el port a Calypso de Manuel Teira
([teiram/calypso-ports](https://github.com/teiram/calypso-ports/tree/master/lynx128),
versión 0.1) del core de Kyp ([Kyp069/lynx128](https://github.com/Kyp069/lynx128)), que es
un submódulo que **no se modifica**. La Poseidon tiene el core original de Kyp, así que aquí
no se compila para ella; la MiST y la SiDi solo tenían el Lynx 48/96.

| | SiDi128 | MiST | SiDi |
|---|---|---|---|
| FPGA | 10CL120 | EP3C25 | EP4CE22 |
| Vídeo | VGA 8 bits | VGA 6 bits | VGA 6 bits |
| Audio | I2S | sigma-delta | sigma-delta |
| HDMI | sí, con sonido | – | – |

## HDMI (SiDi128)

En la SiDi128 el core también saca la imagen por el conector HDMI (transmisor ITE IT6613),
con sonido, siempre a 31 kHz (con el doblador de líneas), sea cual sea el ajuste de 15/31
kHz de la salida VGA.

- El ARM de la placa configura el transmisor por I2C 1-2 s después de cargar el core. El core
  espera en reset 2,5 s al encender (no tras el reset del OSD), para que su primera pantalla
  salga en la tele.
- La salida HDMI tiene su propia cadena de vídeo (`rtl/hdmi_sidi128.sv`) y la temporización
  de vídeo (el 6845) no tiene reset, así que la tele no pierde el sincronismo al hacer reset.

## Estado

Compila y cumple tiempos en las tres placas (MiST con Quartus 13.1, las demás con 17.0):

| | MiST | SiDi | SiDi128 |
|---|---|---|---|
| Elementos lógicos | 10.733 (44 %) | 10.335 (46 %) | 11.405 (10 %) |
| Bloques de memoria M9K | 10 de 66 | 11 de 66 | 16 de 432 |
| Peor setup / hold | 0,71 / 0,09 ns | 0,92 / 0,14 ns | 0,85 / 0,14 ns |

En simulación (`sim/run.sh`, con la ROM) el core con la SDRAM hace los mismos accesos de CPU
y da la misma imagen que el original, con un retardo del reloj del chip de 0 a 5 ns. Aún sin
probar en las placas: se agradecen los informes. Los `.rbf` están en `releases/`.

## Uso

`LYNX128.ROM` tiene que estar en la carpeta raíz de la SD o en la carpeta del core. Tiene
32 KB: las tres ROM del Lynx 128 (8 KB cada una, en orden) y la ROM del disco (8 KB). La de
`releases/` es la del port a Calypso.

### Discos

*Load Disk* usa imágenes LDF, en las que se puede escribir: las de 200 KB tienen una cara y
las de 800 KB dos. Después de cada reset hay que escribir `XROM` para arrancar el sistema de
disco. Luego, siempre con `EXT` delante:

| Comando | |
|---|---|
| `EXT DIR` | ficheros del disco |
| `EXT LOAD "NOMBRE"` | carga un programa BASIC, y después `RUN` |
| `EXT MLOAD "NOMBRE"` | carga un programa en código máquina |
| `EXT INFO "NOMBRE"` | Type=B es BASIC, Type=M código máquina |
| `EXT SAVE "NOMBRE"` | guarda el programa BASIC |
| `EXT ERASE "NOMBRE"` | borra un fichero |
| `EXT FORMAT` | borra todo el disco |
| `EXT BOOT` | arranca CP/M, con su disco |

Sin `EXT` los comandos son para la cinta.

### Cintas

*Load Tape* usa ficheros TZX. Se escribe `TAPE 5`, la velocidad de la mayoría, después
`LOAD "NOMBRE"`, o `MLOAD "NOMBRE"` para código máquina, y se pone en marcha la cinta con
*Play Tape* o Re Pág. El ordenador para el motor cuando no lo necesita. *Stop Tape* o Av Pág
vuelve al principio.

La mayoría de los juegos son para el Lynx 48 y 96 y no funcionan en el 128, que tiene otra
memoria: hay que buscar 128K en el nombre.

## Teclas

| Tecla | Lynx |
|---|---|
| Bloq Despl | BREAK |
| Esc | ESC |
| Bloq Mayús | SHIFT LOCK |
| F9 | reset |
| Re Pág | pone en marcha la cinta |
| Av Pág | para la cinta |

## OSD

| Opción | Notas |
|---|---|
| Load Disk | `.LDF` |
| Load Tape | `.TZX` |
| Play Tape, Stop Tape | |
| Tape Sound | se oye la cinta |
| Scanlines | |
| Swap Joysticks | |
| Reset | |

El LED se enciende mientras se carga la ROM, se usa la tarjeta SD o suena la cinta.

## Cambios respecto al port a Calypso

- Top de placa (`rtl/lynx128_mist_top.sv`) para las tres placas, elegida con una macro en
  cada `.qsf`: reloj de 27 o 50 MHz, VGA de 6 u 8 bits, audio sigma-delta o I2S, HDMI.
- Relojes de 96 y 48 MHz, exactos desde 27 MHz (32/9) y desde 50 MHz (48/25).
- SDRAM (`rtl/lynx_ram.sv`): `SDRAM_CLK` es el reloj de 96 MHz invertido en el registro DDIO
  del pin (en Calypso es una salida del PLL 2 ns adelantada). El dato del chip se toma con un
  reloj 7,5 ns posterior al del controlador y pasa a este en el flanco siguiente, así que el
  controlador conserva la temporización del de Calypso. `sim/run.sh` ejecuta el core con el
  modelo de la SDRAM frente al original con una memoria por banco (`DCK` es el retardo del
  reloj del chip).
- Sin la entrada de audio para la cinta: estas placas no la tienen, la cinta viene del
  fichero.
- Escritura segura en la SD (`rtl/user_io_sd.v`, `rtl/sd_guard.sv`): ninguna escritura va a una unidad sin imagen, y si cambias el disco
  mientras se está grabando, el resto no va al nuevo. La orden termina con error, pero el
  programa puede seguir con otras: mejor no cambiar el disco mientras trabaja.
  Además, el disco y la cinta se turnan para usar la tarjeta: una escritura ya no puede llevarse el bloque de la cinta.

## Compilar

```
git clone --recursive https://github.com/rwmist-devel/Lynx128_MiST.git
```

Cada placa tiene su proyecto en `boards/<placa>/` (`lynx128_<placa>.qpf`): Quartus II 13.1
para la MiST (la última versión con Cyclone III) y Quartus Prime Lite 17.0 para las demás. Los
PLL y los `.qsf` los genera `tools/mkboards.py` (también crea un proyecto para Poseidon, que
se borra):

```
python3 tools/mkboards.py . lynx128 lynx128_mist_top lynx128.sdc "48/25" "48/25@7500" "24/25"
```

Las restricciones de tiempos son comunes a todas las placas (`boards/lynx128.sdc`). GitHub
Actions (`.github/workflows/build.yml`) compila las tres placas y guarda los `.rbf` como
artefacto; una etiqueta `v*` crea además una release.

## Créditos

- **Kyp (Kyp069)**: el core del Lynx 128.
- **Manuel Teira (teiram)**: el port a Calypso, con la memoria en la SDRAM.
- **Daniel Wallner y otros**: el T80.
- **mist-devel**: mist-modules y el firmware de MiST.

## Agradecimientos

- Al **[Retro-Wiki](https://www.retrowiki.es) FPGA-dev Team**.
- A **Ron (RetroCripta)**, por sus ideas y por probar las versiones.

## Ayuda de IA y recursos

Partes de este port se han desarrollado con la ayuda de Claude (Anthropic): código,
simulación y documentación. El acceso lo ha proporcionado
[Advanced Computer Trading, S.L.](https://www.actsl.com), que ha autorizado su publicación.
Las decisiones de diseño, la integración, las pruebas en hardware y la revisión final son
del autor.

## Licencia

Este programa es software libre: puedes redistribuirlo y/o modificarlo bajo los términos de
la Licencia Pública General GNU publicada por la Free Software Foundation, en su versión 3 o
(a tu elección) cualquier versión posterior. Ver [LICENSE](LICENSE).

Hace falta la versión 3 porque los ficheros de mist-modules son GPL v3 o posterior. El core de
Kyp mantiene su propia licencia (ver su fichero LICENSE); el top del port a Calypso es GPL v2
o posterior y sus demás ficheros no llevan aviso (calypso-ports no tiene fichero LICENSE). La
ROM de `releases/` pertenece a sus dueños.

## Exención de responsabilidad

Este proyecto se ofrece "tal cual", sin garantía de ningún tipo. Los autores no serán
responsables de ningún daño derivado de su uso; úsalo bajo tu propia responsabilidad.

---

Port de Shaeon (Carlos Palmero).
