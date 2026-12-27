	cpu	386
	org	100h
	bits	16

	%include "common/dostext_sd.asm"

	segment	.text

main:	push	ds
	pop	es
	mov	di,VesaInfo
	mov	ax,4f00h
	int	10h
	cmp	ax,4fh
	jz	.ok
	puts	13,10,"VESA BIOS Extensions not found.",13,10
	mov	ax,4c01h
	int	21h
.ok:	puts	13,10,"VESA BIOS Extensions version "
	mov	ax,[VesaInfo+4]
	push	ax
	mov	al,ah
	call	printdec_8
	putc	'.'
	pop	ax
	call	printdec_8
	puts	" reported.",13,10,"OEM Identifier: "
	push	ds
	lds	si,[VesaInfo+6]
	call	pstrz
	pop	ds
	puts	13,10,"Capabilities word: "
	mov	eax,[VesaInfo+10]
	call	printhex_32
	puts	13,10,"Supported video modes:",13,10,13,10
	les	si,[VesaInfo+14]
.lp:	mov	ax,[es:si]
	add	si,2
	cmp	ax,0ffffh
	je	.done
	call	mode_info
	jmp	.lp
.done:	mov	ax,4c00h
	int	21h

mode_info:
	push	es
	push	si
	push	ax
	push	ax
	puts	"Mode "
	pop	ax
	call	printhex_16
	mov	ax,4f01h
	pop	cx
	push	ds
	pop	es
	mov	di,ModeInfo
	int	10h
	cmp	ax,4fh
	je	.ok
	puts	" not supported."
	jmp	.end
.ok:	puts	": "
	mov	ax,[ModeInfo + 18]
	call	printdec_16
	putc	'x'
	mov	ax,[ModeInfo + 20]
	call	printdec_16
	puts	", "
	mov	al,[ModeInfo + 25]
	call	printdec_8
	puts	" bpp, "
	mov	ax,[ModeInfo + 16]
	call	printdec_16
	puts	" bytes per scan line",13,10,"   - Window A: "
	mov	al,[ModeInfo + 2]
	mov	dx,[ModeInfo + 8]
	call	window_dat
	puts	"   - Window B: "
	mov	al,[ModeInfo + 3]
	mov	dx,[ModeInfo + 10]
	call	window_dat
	puts	"   - Window granularity: "
	mov	ax,[ModeInfo + 4]
	call	printdec_16
	puts	" KB",13,10,"   - Window Size: "
	mov	ax,[ModeInfo + 6]
	call	printdec_16
	puts	" KB",13,10
	mov	al,[ModeInfo + 28]
	test	al,al
	jz	.lfb0
	puts	13,10,"   - "
	mov	al,[ModeInfo + 26]
	call	printdec_8
	puts	" banks of "
	mov	al,[ModeInfo + 28]
	call	printdec_8
	puts	" KB each",13,10
.lfb0:	puts	"   - Linear framebuffer "
	test	byte [ModeInfo], 0x80
	jnz	.lfb
	puts	"not supported"
	jmp	.end
.lfb:	puts	"at 0x"
	mov	eax,[ModeInfo + 40]
	call	printhex_32
.end:	puts	13,10,13,10
	pop	si
	pop	es
	ret

	;; Print window-specific information.
	;; AL = attributes byte, DX = Segment
window_dat:
	test	dx,dx
	jnz	.ok
	puts	"not available",13,10
	ret
.ok:	push	dx
	test	al,1
	jnz	.ok2
	puts	"fixed-window, "
.ok2:	and	al,6
	cmp	al,6
	jne	.notrw
	puts	"read/write"
	jmp	.seg
.notrw:	cmp	al,4
	jne	.notwo
	puts	"write-only"
	jmp	.seg
.notwo:	cmp	al,2
	jne	.seg
	puts	"read-only"
.seg:	puts	", segment 0x"
	pop	ax
	call	printhex_16
	puts	13,10
	ret

	;; Print null-terminated string at DS:SI.
pstrz:	lodsb
	test	al,al
	jz	.end
	mov	dl,al
	mov	ah,2
	int	21h
	jmp	pstrz
.end:	ret

printdec_8:
	xor	ah,ah
printdec_16:
	movzx	eax,ax
printdec_32:
	mov	dx,0ffffh
	push	dx
	mov	ebx,10
.lp:	xor	edx,edx
	div	ebx
	add	dx,48
	push	dx
	test	eax,eax
	jnz	.lp
.lp2:	pop	dx
	test	dx,dx
	js	.done
	mov	ah,2
	int	21h
	jmp	.lp2
.done:	ret

printhex_32:
	push	eax
	shr	eax,16
	call	printhex_16
	pop	eax
printhex_16:
	push	ax
	mov	al,ah
	call	printhex_8
	pop	ax
printhex_8:
	push	ax
	shr	al,4
	call	printhex_4
	pop	ax
printhex_4:
	and	al,15
	add	al,48
	cmp	al,58
	jb	.ok
	add	al,7
.ok:	mov	dl,al
	mov	ah,2
	int	21h
	ret


	segment	.bss
VesaInfo:
	resb	512
ModeInfo:
	resb	256
