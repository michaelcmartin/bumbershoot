	org	100h
	bits	16

	segment	.data
m8str:	db	"Mode 08h",0
m9str:	db	"Mode 09h",0
mastr:	db	"Mode 0Ah",0
jrstr:	db	"(PCjr protocol)",0
t1kstr:	db	"(Tandy 1000 protocol)",0

	segment	.text

	push	es
	call	mode8
	call	mode9
	call	mode9t
	call	modea
	pop	es
	call	keen0
	call	keen1
	call	mode3
	ret

mode3:	mov	ax,3			; Back to text mode
	int	10h
	ret

mode8:	mov	ax,8			; 160x200x16 mode
	int	10h

	mov	cx,80
	mov	ax,0xb800
	mov	es,ax
	xor	ax,ax
	mov	di,ax
.lp:	mov	[es:di],al
	shr	al,1
	shr	al,1
	shr	al,1
	shr	al,1
	inc	al
	and	al,15
	mov	[es:di+0x2000],al
	inc	al
	shl	al,1
	shl	al,1
	shl	al,1
	shl	al,1
	add	di,81
	loop	.lp

	mov	si,m8str
	mov	dx,0x0104
	mov	bl,14
	call	bios_str
	call	read_key
	ret


mode9:	mov	ax,9			; 320x200x16 mode
	int	10h

	mov	cx,50
	mov	ax,0xb800
	mov	es,ax
	xor	ax,ax
	mov	di,ax
	mov	bx,0xfef6
	mov	dx,0x3df
.lp:	mov	[es:di],al
	shr	al,1
	shr	al,1
	shr	al,1
	shr	al,1
	inc	al
	and	al,15
	mov	[es:di+0x2000],al
	xchg	al,bh
	out	dx,al
	xchg	al,bh
	inc	al
	shl	al,1
	shl	al,1
	shl	al,1
	shl	al,1
	mov	[es:di+1],al
	shr	al,1
	shr	al,1
	shr	al,1
	shr	al,1
	inc	al
	and	al,15
	mov	[es:di+0x2001],al
	inc	al
	shl	al,1
	shl	al,1
	shl	al,1
	shl	al,1
	add	di,162
	xchg	al,bl
	out	dx,al
	xchg	al,bl
	loop	.lp

	mov	dx,0x0108
	mov	bx,14
	mov	si,m9str
	call	bios_str
	mov	dx,0x0205
	mov	si,jrstr
	call	bios_str
	call	read_key
	ret


mode9t:	mov	ax,9			; 320x200x16 mode
	int	10h

	mov	cx,50
	mov	ax,0xb800
	mov	es,ax
	xor	ax,ax
	mov	di,ax
.lp:	mov	[es:di],al
	shr	al,1
	shr	al,1
	shr	al,1
	shr	al,1
	inc	al
	and	al,15
	mov	[es:di+0x2000],al
	inc	al
	shl	al,1
	shl	al,1
	shl	al,1
	shl	al,1
	mov	[es:di+0x4001],al
	shr	al,1
	shr	al,1
	shr	al,1
	shr	al,1
	inc	al
	and	al,15
	mov	[es:di+0x6001],al
	inc	al
	shl	al,1
	shl	al,1
	shl	al,1
	shl	al,1
	add	di,162
	loop	.lp

	mov	dx,0x010b
	mov	bx,14
	mov	si,m9str
	call	bios_str
	mov	dx,0x0205
	mov	si,t1kstr
	call	bios_str
	call	read_key
	ret


modea:	mov	ax,0ah			; 640x200x4 mode
	int	10h

	mov	dx,03DFh
	mov	bx,0FEF6h
	mov	ax,0b800h
	mov	es,ax
	;; DOSbox doesn't always clear the screen here, so do that
	;; by hand
	xor	ax,ax
	mov	cx,2000h
	xor	di,di
	rep	stosw
	mov	al,bh
	out	dx,al
	xor	ax,ax
	mov	cx,2000h
	xor	di,di
	rep	stosw
	mov	al,bl
	out	dx,al
	;; Now draw our image
	mov	cx,50
	xor	di,di
	xor	si,si
.lp:	mov	ax,[.table+si]
	mov	[es:di],ax
	mov	ax,[.table+2+si]
	mov	[es:di+2000h],ax
	mov	al,bh
	out	dx,al
	mov	ax,[.table+4+si]
	mov	[es:di],ax
	mov	ax,[.table+6+si]
	mov	[es:di+2000h],ax
	mov	al,bl
	out	dx,al
	add	si,8
	and	si,15
	test	si,si
	jnz	.ok
	add	di,2
.ok:	add	di,160
	loop	.lp
	mov	dx,0x0108
	mov	bx,3
	mov	si,mastr
	call	bios_str
	mov	dx,0x0205
	mov	si,jrstr
	call	bios_str
	call	read_key
	ret
.table:	dw	0,40h,2000h,1010h
	dw	0,4,200h,101h

;;; Write null-terminated string in DS:SI to row DH col DL with color BL
bios_str:
	xor	bh,bh
.lp:	mov	ah,2
	int	10h
	inc	dl
	lodsb
	test	al,al
	jz	.end
	mov	cx,1
	mov	ah,9
	int	10h
	jmp	.lp
.end:	ret

keen0:	mov	ax,9			; 320x200x16 mode
	int	10h
	mov	si,img1
	jmp	disp

keen1:	mov	ax,9
	int	10h
	mov	si,img2
	;; Fall through into disp

disp:	mov	di,decomp
	call	lz4dec
	push	es
	mov	ax,0b800h		; Segment B800
	mov	es,ax
	mov	dx,3dfh			; Memory mapper port

	mov	si,decomp		; Copy the first half
	xor	di,di
	mov	cx,8000
	rep	movsb
	mov	di,2000h
	mov	cx,8000
	rep	movsb

	mov	al,0feh			; Switch to second half
	out	dx,al

	xor	di,di			; Copy the second half
	mov	cx,8000
	rep	movsb
	mov	di,2000h
	mov	cx,8000
	rep	movsb

	mov	al,0f6h			; Back to first half
	out	dx,al

	pop	es
	;; Fall through into read_key

read_key:
	mov	ah, 6
	mov	dl, 0ffh
	int	21h
	je	read_key
	test	al,al
	jne	.ok
	mov	ah, 6
	mov	dl, 0ffh
	int	21h
	mov	ah,al
	xor	al,al
.ok:	ret

	%include	"../asm/lz4core/lz4u_8086.asm"

img1:	incbin	"res/ega0jr.bin"
img2:	incbin	"res/ega1jr.bin"

	segment	.bss
decomp:	resb	32768
bssend:
