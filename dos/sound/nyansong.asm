	cpu	8086
	bits	16
	org	100h

	segment	.text

	mov	dx,msg
	mov	ah,9
	int	21h

	call	setup_psg
	call	setup_timer		; Setup
mainlp:	call	wait_tick		; Main loop
	call	music_tick
	call	kbhit
	jnc	mainlp
	call	teardown_timer		; Cleanup and exit
	call	teardown_psg
	mov	ax,0x4c00
	int	21h

	segment	.data
msg:	db	"Nyan Cat",13,10,"--------",13,10,13,10
	db	"Adapted from an arrangement by",13,10
	db	"Vincent Johnson to the SN7 PSG",13,10,13,10
	db	"Press any key to quit",13,10,"$"

; ********** Music Driver **********
	segment	.data
music_ptr:	dw	song
music_vol:	db	0x1f,0x1f,0x1f
music_wait:	db	1

	segment	.bss
music_jrcfg:	resb	1

PSG	equ	0xc0

	segment	.text
music_tick:
	dec	byte [music_wait]
	jnz	.decay
	mov	si,[music_ptr]
	lodsb
	test	al,al
	jnz	.nolp
	mov	si,segno
	lodsb
.nolp:	mov	[music_wait],al
	lodsb
	test	al,al
	jz	.v2
	out	PSG,al
	lodsb
	out	PSG,al
	mov	byte [music_vol],7
.v2:	lodsb
	test	al,al
	jz	.v3
	out	PSG,al
	lodsb
	out	PSG,al
	mov	byte [music_vol+1],7
.v3:	lodsb
	test	al,al
	jz	.vdone
	out	PSG,al
	lodsb
	out	PSG,al
	mov	byte [music_vol+2],7
.vdone:	mov	[music_ptr],si
.decay:	mov	al,[music_vol]		; Decay voice 1 volume
	cmp	al,0x1f
	je	.nd1
	inc	al
	mov	[music_vol],al
.nd1:	shr	al,1
	or	al,0x90
	out	PSG,al
	mov	al,[music_vol+1]	; Decay voice 2 volume
	cmp	al,0x1f
	je	.nd2
	inc	al
	mov	[music_vol+1],al
.nd2:	shr	al,1
	or	al,0xb0
	out	PSG,al
	mov	al,[music_vol+2]	; Decay voice 3 volume
	cmp	al,0x1f
	je	.nd3
	inc	al
	mov	[music_vol+2],al
.nd3:	shr	al,1
	or	al,0xd0
	out	PSG,al
	ret

setup_psg:
	call	psg_silence
	in	al,0x61			; Enable PSG output on PCjr
	mov	[music_jrcfg],al
	or	al,0x60
	out	0x61,al
	ret

teardown_psg:
	call	psg_silence
	mov	al,[music_jrcfg]	; Restore original sound setup on PCjr
	out	0x61,al
	ret

psg_silence:
	mov	al,0x9f
	mov	cx,4
.lp:	out	PSG,al
	add	al,0x20
	loop	.lp

	segment	.data
song:	incbin	"../../genesis/res/nyansong.bin"
segno	equ	song+130

; ********** 60Hz Timer **********

	segment	.bss
biostick:	resb	4

	segment	.data
subtick:	dw	0
time:	dw	0

	segment	.text
timer_v	equ	(0x1234DC / 60) & 0xfffe
setup_timer:
	push	es
	push	ds
	mov	ax,0x3508		; Record original IRQ handler
	int	21h
	mov	[biostick],bx
	mov	bx,es
	mov	[biostick+2],bx

	mov	dx,timer_h		; Set new IRQ0
	mov	ax,cs
	mov	ds,ax
	mov	ax,0x2508
	int	21h

	cli				; Reprogram system timer to 60Hz
	mov	al,0x36
	out	0x43,al
	mov	ax,timer_v
	out	0x40,al
	mov	al,ah
	out	0x40,al
	sti

	pop	ds
	pop	es
	ret

teardown_timer:
	cli
	mov	al,0x36			; Slow timer back to 18.2 Hz
	out	0x43,al
	xor	al,al
	out	0x40,al
	out	0x40,al
	sti
	push	ds
	lds	dx,[biostick]		; Restore original BIOS IRQ handler
	mov	ax,0x2508
	int	21h
	pop	ds
	ret

timer_h:
	push	ds			; Save registers
	push	ax
	push	bx
	push	cs			; Handler's DS = CS, we're tiny model
	pop	ds
	inc	word [time]		; Bump timer
	add	word [subtick],timer_v	; Bump BIOS IRQ tick counter
	jnc	.nobios			; If carry, forward to BIOS
	mov	bx,biostick
	pushf				; PUSHF/CALL FAR to fake an interrupt
	call	far [ds:bx]
	jmp	.end
.nobios:
	mov	al,0x20			; Ack IRQ on our own if we don't
	out	0x20,al			; forward to BIOS
.end:	pop	bx			; Restore registers on the way out
	pop	ax
	pop	ds
	iret

wait_tick:
	mov	ax,[time]
.spin:	cmp	ax,[time]
	je	.spin
	ret

; ********** Keyboard Scanner **********
kbhit:	mov	ah,6
	mov	dl,0xff
	int	21h
	jnz	.yes
	clc
	ret
.yes:	mov	ah,6			; Clear reads, including extended
	mov	dl,0xff
	int	21h
	jnz	.yes
	stc
	ret
