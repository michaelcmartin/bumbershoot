	cpu	8086
	bits	16
	org	100h

	mov	ax,0dh			; Enter 320x200x16 EGA mode
	int	10h

	mov	si,img1
	call	show_img

	mov	dx,3c4h			; Write to all 4 planes
	mov	ax,0ff02h
	out	dx,ax


	mov	si,msg
	call	blit_text

	mov	dx,3ceh
	mov	ax,100h			; Force blue plane on
	out	dx,ax
	inc	al
	out	dx,ax

	mov	si,msg2
	call	blit_text

	mov	dx,3ceh			; Disable S/R mode
	mov	ax,1
	out	dx,ax

	call	read_key

	push	es
	mov	ax,0a000h
	mov	es,ax
	mov	al,[es:167*40+10]	; Set the latch
	pop	es
	mov	dx,3ceh			; Set OR mode
	mov	ax,1003h
	out	dx,ax
	mov	si,msg3
	call	blit_text
	mov	si,msg4
	call	blit_latched_text
	mov	dx,3ceh			; Back to copy mode
	mov	ax,3
	out	dx,ax
	call	read_key

	call	colorbars

	mov	si,img0
	call	show_img

	mov	dx,3c4h			; All planes active
	mov	ax,0f02h
	out	dx,ax
	mov	si,msg5
	call	blit_text

	mov	si,msg6
	call	blit_rainbow_text
	call	read_key

	mov	ax,3			; Back to text mode
	int	10h
	ret

	;; Draw text into the EGA screen with a "normal" character blit.
	;; SI = Pointer to zero-terminated list of (dest byte), (asciiz string)
	;;      pairs
blit_text:
	push	es
	mov	ax,0a000h
	mov	es,ax
.lp:	lodsw
	inc	ax
	jz	.fin
	dec	ax
	mov	di,ax
	call	.blit
	jmp	.lp
.fin:	pop	es
.ret:	ret
.blit:	lodsb
	test	al,al
	jz	.ret
	sub	al,32
	cmp	al,70
	jae	.blit
	xor	ah,ah
	mov	cl,3
	shl	ax,cl
	add	ax,font
	push	si
	mov	si,ax
	mov	cx,8
.ltrlp:	movsb
	add	di,39
	loop	.ltrlp
	sub	di,319
	pop	si
	jmp	.blit

	;; Draw text into the EGA screen as above, but latch each target byte first.
	;; SI = Pointer to zero-terminated list of (dest byte), (asciiz string)
	;;      pairs
blit_latched_text:
	push	es
	mov	ax,0a000h
	mov	es,ax
.lp:	lodsw
	inc	ax
	jz	.fin
	dec	ax
	mov	di,ax
	call	.blit
	jmp	.lp
.fin:	pop	es
.ret:	ret
.blit:	lodsb
	test	al,al
	jz	.ret
	sub	al,32
	cmp	al,70
	jae	.blit
	xor	ah,ah
	mov	cl,3
	shl	ax,cl
	add	ax,font
	push	si
	mov	si,ax
	mov	cx,8
.ltrlp:	mov	al,[es:di]
	movsb
	add	di,39
	loop	.ltrlp
	sub	di,319
	pop	si
	jmp	.blit

	;; Draw text into the EGA screen as above, but with drop shadows and lots
	;; of colors to give Write Mode 2 a workout
	;; SI = Pointer to zero-terminated list of (dest byte), (asciiz string)
	;;      pairs
blit_rainbow_text:
	push	es
	mov	ax,0a000h
	mov	es,ax
	mov	dx,3ceh
	mov	ax,205h			; Write mode 2
	out	dx,ax
.lp:	lodsw
	inc	ax
	jz	.fin
	dec	ax
	mov	di,ax
	call	.blit
	jmp	.lp
.fin:	pop	es
	mov	dx,3ceh			; Restore write mode 0
	mov	ax,5
	out	dx,ax
.ret:	ret
.blit:	lodsb
	test	al,al
	jz	.ret
	sub	al,32
	cmp	al,70
	jae	.blit
	xor	ah,ah
	mov	cl,3
	shl	ax,cl
	add	ax,font
	push	si
	mov	si,ax
	mov	cx,8
	mov	bx,809h
	mov	al,8			; Lock in on bitmask register
	out	dx,al
	inc	dx
.ltrlp:	mov	al,[es:di]		; Latch target byte
	lodsb				; Load scanline
	out	dx,al			;   and set bitmask to it
	mov	[es:di],bl		;   and draw it
	add	di,40			; Next scanline
	shr	al,1			; Shift previous scanline
	out	dx,al
	mov	al,[es:di]		; Latch next scanline
	mov	[es:di],bh		;    and draw shadow
	inc	bl
	loop	.ltrlp
	sub	di,319
	pop	si
	dec	dx
	jmp	.blit

colorbars:
	push	es
	mov	ax,0a000h
	mov	es,ax
	mov	dx,3c4h			; All planes active
	mov	ax,0f02h
	out	dx,ax
	mov	dx,3ceh
	dec	al			; All planes S/R enabled
	out	dx,ax
	xor	bx,bx			; BX holds our colorset command
	mov	cx,8
	xor	di,di
.lp:	mov	ax,bx			; Set even color
	out	dx,ax
	stosb				; 24 pixels...
	stosb
	stosb
	dec	di			; But back up for next color start
	inc	bh			; Select next color
	mov	ax,bx
	out	dx,ax
	mov	ax,0f08h		; Only rewrite last half of byte
	out	dx,ax
	or	[es:di],al		; Read-and-modify in one step
	mov	ax,0ff08h		; Restore 8-bit operation
	out	dx,ax
	inc	di			; Advance pointer again
	stosb				;   and write the last 16 pixels
	stosb				;   for this color bar
	inc	bh			; Next color for next iteration
	loop	.lp
	;; At this point DI is the start of line 2, and we can fill the whole
	;; screen with the complete color bars by copying (8000-40) pixels to
	;; DI from the top of the screen. We can do that with write mode 1.
	mov	ax,105h			; Set write mode 1
	out	dx,ax
	xor	si,si			; Copy from byte 0
	mov	cx,7960
	push	ds			; Copy from video memory
	push	es
	pop	ds
	rep	movsb
	pop	ds			; Restore data segment
	mov	ax,5			; Restore Write Mode 0
	out	dx,ax

	pop	es
	jmp	read_key

show_img:
	mov	di,decomp		; Decompress data in DS:SI
	call	lz4dec
	push	es
	mov	ax,0a000h		; Temporarily set ES to A000
	mov	es,ax

	;; Hard-reset the default Write Mode 0
	mov	dx,3ceh
	mov	ax,1			; Disable S/R mode
	out	dx,ax
	mov	al,3			; Copy mode, Rotate 0
	out	dx,ax
	mov	al,5			; Write mode 0, Read mode 0
	out	dx,ax
	mov	ax,0ff08h		; All bits active
	out	dx,ax

	;; Now blit out all four planes
	mov	dx,3c4h			; Select Map Mask
	mov	al,2
	out	dx,al
	inc	dx			; Point DX at the data register
	mov	si,decomp
	mov	al,1			; Start at plane 0
.lp:	out	dx,al			; Set plane
	shl	al,1			; Shift to next plane in AL
	xor	di,di			; Copy plane to A000:0000
	mov	cx,8000
	rep	movsb
	cmp	al,16			; Continue until all 4 planes blitted
	jnz	.lp
	pop	es			; Restore ES on the way out
	;; Fall through into read_key

read_key:
	mov	ah,6
	mov	dl,255
	int	21h
	je	read_key
	test	al,al
	jne	.ok
	mov	ah,6
	mov	dl,255
	int	21h
	mov	ah,al
	xor	al,al
.ok:	ret

	%include	"../asm/lz4core/lz4u_8086.asm"

msg:	dw	967
	db	"`dddddddddddddddddddddddda",0
	dw	1287
	db	"e A CRUDE BUT FUNCTIONAL e",0
	dw	1607
	db	"e        TEXT BOX        e",0
	dw	1927
	db	"bddddddddddddddddddddddddc",0
	dw	0xffff

msg2:	dw	2567
	db	"`dddddddddddddddddddddddda",0
	dw	2887
	db	"e                        e",0
	dw	3207
	db	"e                        e",0
	dw	3527
	db	"e                        e",0
	dw	3847
	db	"e                        e",0
	dw	4167
	db	"bddddddddddddddddddddddddc",0
	dw	3053
	db	"NOW SUPPORTING",0
	dw	3653
	db	"W",0
	dw	3534
	db	"O",0
	dw	3575
	db	"B",0
	dw	3696
	db	"B",0
	dw	3497
	db	"L",0
	dw	3618
	db	"Y",0
	dw	3700
	db	"LETTERS",0
	dw	0xffff

msg3:	dw	3375
	db	"  OOPS  ",0
	dw	0xffff

msg4:	dw	6413
	db	"ALL BETTER NOW",0
	dw	0xffff

msg5	dw	3525
	db	"`ddddddddddddddddddddddddddda",0
	dw	3845
	db	"e                           e",0
	dw	4165
	db	"bdddddddddddddddddddddddddddc",0
	dw	0xffff

msg6:	dw	3847
	db	"RAINBOW PARTY SHADOW BLIT",0
	dw	0xffff

img0:	incbin	"res/ega0.bin"
img1:	incbin	"res/ega1.bin"
font:	incbin	"../asm/fonts/sinestra.bin",256,256
	incbin	"../asm/fonts/sinestra.bin",0,256
	db	0x00,0x00,0x3f,0x20,0x20,0x27,0x24,0x24
	db	0x00,0x00,0xfc,0x04,0x04,0xe4,0x24,0x24
	db	0x24,0x24,0x27,0x20,0x20,0x3f,0x00,0x00
	db	0x24,0x24,0xe4,0x04,0x04,0xfc,0x00,0x00
	db	0x00,0x00,0xff,0x00,0x00,0xff,0x00,0x00
	db	0x24,0x24,0x24,0x24,0x24,0x24,0x24,0x24

	segment	.bss
decomp:	resb	32000
