	cpu	386
	org	100h
	bits	16

	%include "common/dostext_sd.asm"

	segment	.text

	call	test_xms
	puts	13,10,"----------",13,10
	call	test_ems

	mov	ax,4c00h
	int	21h

test_ems:
	mov	ah,40h
	int	67h
	test	ah,ah
	jz	.ok
	puts	13,10,"EMM driver not installed."
	ret
.ok:	puts	13,10,"EMM driver reports version: "
	mov	ah,46h
	int	67h
	push	ax
	shr	al,4
	call	printhex_4
	putc	'.'
	pop	ax
	call	printhex_4
	puts	13,10,"   - Page frame at segment 0x"
	mov	ah,41h
	int	67h
	mov	ax,bx
	call	printhex_16
	puts	13,10,"   - Available pages: "
	mov	ah,42h
	int	67h
	movzx	edx,dx
	movzx	ebx,bx
	push	edx
	push	edx
	push	ebx
	mov	eax,ebx
	call	printdec_32
	puts	" ("
	pop	eax
	shl	eax,4
	call	printdec_32
	puts	" KB)",13,10,"   - Total pages: "
	pop	eax
	call	printdec_32
	puts	" ("
	pop	eax
	shl	eax,4
	call	printdec_32
	puts	" KB)",13,10,13,10,"Physical page map:",13,10
.ppg:	mov	ax,ds
	mov	es,ax
	mov	di,EmsPg
	mov	ax,5800h
	int	67h
	test	ah,ah
	jz	.p_ok
	puts	"   - No page map available",13,10
	ret
.p_ok:	mov	si,di
.p_lp:	push	cx
	puts	"     0x"
	lodsw
	call	printhex_16
	puts	" -> 0x"
	lodsw
	call	printhex_16
	puts	13,10
	pop	cx
	loop	.p_lp
	ret

test_xms:
	mov	ax,4300h
	int	2fh
	cmp	al,80h
	je	.ok
	puts	13,10,"XMM driver not installed."
	ret
.ok:	puts	13,10,"XMM driver reports version: "
	mov	ax,4310h
	push	es
	int	2fh
	mov	[XmsFn],bx
	mov	[XmsFn+2],es
	pop	es
	xor	ah,ah
	call	far [XmsFn]
	push	ax
	mov	al,ah
	call	printhex_4
	putc	'.'
	pop	ax
	call	printhex_8
	puts	13,10,"   - Control function at: "
	mov	ax,[XmsFn+2]
	call	printhex_16
	putc	':'
	mov	ax,[XmsFn]
	call	printhex_16
	mov	ah,7
	call	far [XmsFn]
	test	ax,ax
	jnz	.a20
	puts	13,10,"   - A20 disabled"
	jmp	.a20e
.a20:	puts	13,10,"   - A20 enabled"
.a20e:	puts	13,10,"   - Total free memory: "
	mov	ah,88h
	call	far [XmsFn]
	push	ecx
	push	eax
	mov	eax,edx
	call	printdec_32
	puts	" KB",13,10,"   - Largest available block: "
	pop	eax
	call	printdec_32
	puts	" KB",13,10,"   - Highest ending address of any block: 0x"
	pop	eax
	call	printhex_32
	puts	13,10
	ret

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
XmsFn:	resb	4
EmsPg:	resb	1024
