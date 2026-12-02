#!/bin/sh
cd `dirname $0`
gcc -I../../win32 -o egaproc -O2 ../tools/egaproc.c -lm && \
	gcc -o lz4_unframe -O2 ../../snes/support/lz4_unframe.c && \
	./egaproc ega_sample_00.png && \
	./egaproc ega_sample_01.png && \
	lz4 --best ega_sample_00_jr.bin ega0jr.lz4 && \
	lz4 --best ega_sample_01_jr.bin ega1jr.lz4 && \
	lz4 --best ega_sample_00_ega.bin ega0.lz4 && \
	lz4 --best ega_sample_01_ega.bin ega1.lz4 && \
	./lz4_unframe ega0jr.lz4 && mv compressed.bin ega0jr.bin && \
	./lz4_unframe ega1jr.lz4 && mv compressed.bin ega1jr.bin && \
	./lz4_unframe ega0.lz4 && mv compressed.bin ega0.bin && \
	./lz4_unframe ega1.lz4 && mv compressed.bin ega1.bin && \
	rm *.lz4 ega_sample*.bin egaproc lz4_unframe
gcc -I../../win32 -o svgaproc -O2 ../tools/svgaproc.c -lm && \
	./svgaproc svga_sample_00.png && mv svga_sample_00.bin svga0.bin && \
	rm svgaproc
