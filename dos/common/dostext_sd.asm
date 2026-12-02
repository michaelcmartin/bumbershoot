;;; DOS output convenience functions: puts and putc
;;;
;;; puts assumes a section named ".data" where DS is already
;;; pointed; this makes it probably impractical for programs
;;; using compact or large memory models

%macro	puts	1+

	[section .data]

%%str:	db	%1
	db	'$'

	__?SECT?__

	mov	dx,%%str
	mov	ah,9
	int	21h
%endmacro

%macro	putc	1
	mov	dl,%1
	mov	ah,2
	int	21h
%endmacro
