	cpu	8086
	bits	16

	segment	_TEXT class=CODE
..start:
	mov	ax,DGROUP
	mov	ds,ax
	mov	es,ax
	mov	ss,ax
	mov	sp,stacktop
	mov	bp,sp

	call	mode_set
	jc	end
	push	ax			; Save mode

	mov	si,palette		; Set palette
	mov	cx,768
lp:	mov	al,[si]
	shr	al,1
	shr	al,1
	mov	[si],al
	inc	si
	loop	lp
	mov	ax,ds
	mov	es,ax
	mov	dx,palette
	mov	ax,1012h
	mov	bx,0
	mov	cx,256
	int	10h

fast:	xor	bl,bl			; Assume Window A
	mov	es,[mode_info+8]
	mov	al,[mode_info+2]	; Check if window A is writable
	and	al,5
	cmp	al,5
	je	.aok
	inc	bl			; If A isn't, B must be writable
	mov	es,[mode_info+10]
.aok:	mov	cx,[mode_info+16]
	mov	si,img
	mov	ax,[mode_info+4]
	push	ds
	push	ax
	mov	ax,seg img
	mov	ds,ax
	pop	ax
	call	copy_img2
	pop	ds
	call	read_key

slow:	mov	ax,4f02h		; Re-set mode to clear screen
	mov	bx,[bp-2]
	int	10h
	mov	ax,ds			; Re-set palette
	mov	es,ax
	mov	dx,palette
	mov	ax,1012h
	mov	bx,0
	mov	cx,256
	int	10h
	xor	bl,bl			; Assume Window A
	mov	es,[mode_info+8]
	mov	al,[mode_info+2]	; Check if window A is writable
	and	al,5
	cmp	al,5
	je	.aok
	inc	bl			; If A isn't, B must be writable
	mov	es,[mode_info+10]
.aok:	mov	cx,[mode_info+16]
	mov	si,img
	mov	ax,[mode_info+4]
	push	ds
	push	ax
	mov	ax,seg img
	mov	ds,ax
	pop	ax
	call	copy_img
	pop	ds
	call	read_key

	mov	ax,3
	int	10h

end:	mov	ax,4c00h
	int	21h

	;; Find a suitable 640x480 8bpp mode and set it if possible.
	;; We require the line pitch to be an even number of bytes.
	;; Carry bit is clear on success and set on failure.
	;; On success, mode_info has the mode's information.
mode_set:
	push	ds
	push	es
	push	bp
	mov	bp,sp
	mov	ax,DGROUP		; [BP-4]: far pointer to VesaInfo
	push	ax
	mov	ax,vesa_info
	push	ax
	mov	ax,4f00h		; Load VESA driver info
	les	di,[BP-4]
	int	10h
	cmp	ax,4fh
	jnz	.fail
	lds	si,[BP-4]		; Get the info in DS:SI
	mov	ax,[si+4]		; Are we version >= 1.2?
	cmp	ax,102h
	jl	.old
	push	ds			; mode_info in ES:DI
	pop	es
	mov	di,mode_info
	lds	si,[si+14]		; Load mode list into [DS:SI]
.mloop:	lodsw				; Load next mode
	cmp	ax,0ffffh		; If end of list, fail
	je	.fail
	mov	cx,ax
	mov	ax,4f01h
	int	10h
	cmp	ax,4fh			; Failed to get info? odd, but OK
	jne	.mloop
	cmp	word es:[di+18],640	; Dimensions OK?
	jne	.mloop
	cmp	word es:[di+20],480
	jne	.mloop
	cmp	byte es:[di+25],8
	jne	.mloop
	test	byte es:[di+16],1	; Even byte pitch?
	jnz	.mloop
	call	.try			; Can we set the mode?
	jc	.mloop			; If not, next mode
	jmp	.end			; Success!
.fail:	stc				; Failure...
.end:	mov	ax,cx			; Return last mode tried
	mov	sp,bp
	pop	bp
	pop	es
	pop	ds
	ret
.old:	mov	cx,101h			; VBE <1.2: blindly try 101h
	call	.try
	jmp	.end
.try:	push	ax
	push	bx
	push	cx
	mov	bx,cx
	mov	ax,4f02h
	int	10h
	cmp	ax,4fh
	je	.t1
	stc
	jmp	.t2
.t1:	clc
.t2:	pop	cx
	pop	bx
	pop	ax
	ret

	;; Copy an image into mode 101h, a byte at a time. Very slow.
	;; DS:SI: image pointer
	;; ES: window segment
	;; AL: window granularity in KB
	;; BL: window identifier (0 = A, 1 = B)
	;; CX: bytes per scanline
copy_img:
	push	ds
	push	si
	push	di
	push	bp
	mov	bp,sp
	add	al,al			; AX = AL * 1024
	add	al,al
	mov	ah,al
	xor	al,al
	push	ax			; [BP-2]: granularity threshold
	xor	bh,bh			;     (0 = 64KB)
	push	bx			; [BP-4]: window selector (0 = A, 1 = B)
	push	cx			; [BP-6]: bytes per scanline
	xor	dx,dx			; DX: currently active window address
					; CX: remaining bytes per dest scanline
	mov	ax,4f05h		; Select start of framebuffer
	int	10h			;     (BH/BL still OK here)
	mov	bx,640			; BX: remaining bytes per src scanline
	mov	ax,5			; [BP-8]: outer loop counter
	push	ax			;     (total banks used)
	mov	ax,0b000h		; [BP-10]: inner loop counter
	push	ax			;     (last bank size)
	xor	di,di			; DI: dest offset pointer
					; SI: src offset pointer
	;; Pixel copy loop
.loop:	test	cx,cx			; End of dest scanline?
	jnz	.l1
	mov	cx,[bp-6]		; If so, restore dest scanline
	mov	bx,640			;    and src scanline counts
.l1:	dec	cx			; Decrement remaining dest pixels
	test	bx,bx			; Do we have pixels left to copy?
	jz	.l2
	movsb				; If so, copy a pixel...
	dec	bx			; ... decrement remaining src pixels...
	test	si,si			; ... check for end of src segment...
	jnz	.l3
	mov	ax,ds			; ... and increment segment by 64KB
	add	ax,0x1000		;        if at end.
	mov	ds,ax
	jmp	.l3
.l2:	inc	di			; If not, just skip a byte
	jmp	.loop			;     and continue without advancing
.l3:	cmp	di,[bp-2]		; All paths join here:
	jne	.l4			; Are we at granularity threshold?
	xor	di,di			; If so, reset dest offset...
	inc	dx			;    ... increment window pointer
	push	bx			;    ... stash BX
	mov	bx,[bp-4]		;    ... load window selector into BX
	mov	ax,4f05h		;    ... load SVGA BIOS function
	int	10h			;    ... invoke it
	pop	bx			;    ... and restore BX
.l4:	dec	word [bp-10]		; End of loop: decrement inner counter
	jnz	.loop
	dec	word [bp-8]		; If inner=0, decrement outer counter
	jnz	.loop
	;; If both are 0, move on to cleanup
	mov	sp,bp
	pop	bp
	pop	di
	pop	si
	pop	ds
	ret

;;; copy_img2: Copy an image into mode 101h, as much as we can at once.
;;;            Does not optimize the fully-packed case (CX=640).
;;; Args:
;;;   DS:SI: image pointer
;;;   ES: window segment
;;;   AL: window granularity in KB
;;;   BL: window identifier (0 = A, 1 = B)
;;;   CX: bytes per scanline
copy_img2:
	push	ds
	push	si
	push	di
	push	bp
	mov	bp,sp
	add	al,al			; AX=AL << 9
	mov	ah,al
	xor	al,al
	push	ax			; BP-2 = window granularity in words
	sub	cx,640
	shr	cx,1
	push	cx			; BP-4 = between-line stride in words
	mov	ax,2
	push	ax
	mov	ax,5800h
	push	ax			; BP-8: remaining words in image
	mov	ax,si
	shr	ax,1
	neg	ax
	add	ax,8000h
	push	ax			; BP-10: remaining words in DS
	mov	ax,320
	push	ax			; BP-12: remaining words in scanline
	push	word [bp-2]		; BP-14: remaining words in window
	xor	bh,bh			; BX: window selector word
	xor	dx,dx			; DX: current window number
	xor	di,di			; DI: output offset

.loop:	;; Find minimum of our four spans
	mov	ax,[bp-14]		; start with remaining in window
	cmp	ax,[bp-12]		; compare with remaining in scanline
	jbe	.min1
	mov	ax,[bp-12]
.min1:	cmp	ax,[bp-10]		; compare with remaining in DS
	jbe	.min2
	mov	ax,[bp-10]
.min2:	cmp	word [bp-6],0		; If remaining in image > 64k
	jne	.copy			; then it's definitely not minimum
	cmp	ax,[bp-8]
	jbe	.copy
	mov	ax,[bp-8]
.copy:	mov	cx,ax			; Do the copy
	rep	movsw
	sub	[bp-14],ax		; Subtract amount from each value
	sub	[bp-12],ax
	sub	[bp-10],ax
	sub	[bp-8],ax
	sbb	word [bp-6],0		;   (img src is 32-bit)
	mov	ax,[bp-6]
	or	ax,[bp-8]		; Is img src zero?
	jz	.end
	cmp	word [bp-10],0		; Out of source segment?
	jne	.srcok
	mov	ax,ds			;   If so, advance DS 1000h
	add	ax,1000h
	mov	ds,ax
	mov	word [bp-10],8000h	;   and restore our 8000h words
.srcok:	cmp	word [bp-12],0		; Out of scanline?
	jne	.linok
	mov	ax,[bp-4]		;   If so, fetch between-line gap...
	sub	[bp-14],ax		;   ... subtract it from win space...
	add	di,ax			;   ... and add it twice to DI
	add	di,ax
	mov	word [bp-12],320	;   ... and restore our 320 words
.linok:	cmp	word [bp-14],0		; Beyond window granularity?
	jg	.loop			;   If not, copy next batch
	mov	ax,[bp-2]		;   If so, fetch granularity...
	sub	di,ax			;   ... subtract it twice from DI...
	sub	di,ax
	add	[bp-14],ax		;   ... add it to window space
	inc	dx			;   ... increment window pointer...
	mov	ax,4f05h		;   ... load SVGA BIOS function
	int	10h			;   ... invoke it with BX window selector
	jmp	.loop			;   ... off to next batch
.end:	mov	sp,bp
	pop	bp
	pop	di
	pop	si
	pop	ds
	ret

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

	segment	IMG1 class=FAR_DATA align=16
img:	incbin	"res/svga0.bin",300h,10000h
	segment	IMG2 class=FAR_DATA align=16
	incbin	"res/svga0.bin",10300h,10000h
	segment	IMG3 class=FAR_DATA align=16
	incbin	"res/svga0.bin",20300h,10000h
	segment	IMG4 class=FAR_DATA align=16
	incbin	"res/svga0.bin",30300h,10000h
	segment	IMG5 class=FAR_DATA align=16
	incbin	"res/svga0.bin",40300h,10000h

	group	DGROUP	DATA BSS stack

	segment	DATA CLASS=DATA
palette:
	incbin	"res/svga0.bin",0,300h

	segment	BSS CLASS=BSS
vesa_info:
	resb	512
mode_info:
	resb	256

	segment	stack stack CLASS=STACK
	resb	2048
stacktop:

