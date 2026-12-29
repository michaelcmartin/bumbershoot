        org     $4090
        include "zx81text.asm"

        ;; ROM routines
KSCAN   equ     $02bb
DECODE  equ     $07bd
CLS     equ     $0a2a
SCROLL  equ     $0c0e

        ;; System variables
FRAMES  equ     $4034

        ;; Open with all the jump tables so the math can be 8-bit.
        ;; Need to stay on page $40 here, but the JR here should
        ;; enforce that for us
        jr      start
tables:
print_path_fns:
        dw      print_door, print_tunnel, print_cave
proc_path_fns:
        dw      proc_door, proc_tunnel, proc_cave
proc_door_fns:
        dw      door_locked,door_gold,door_lake,door_dragon
proc_cave_fns:
        dw      cave_empty,cave_gold,cave_shaft
        ;; We can fit the data here too, so why not
gold:   dw      0
top_sp: dw      0
ahead:  db      0
left:   db      0
right:  db      0

start:  ld      (top_sp),sp
        call    CLS
main:   ld      hl,0
        ld      (gold),hl
        ;; Unlike the BASIC version we don't print the header
        ;; every move because all the scrolling removes the move
        ;; results from the screen
        call    print
        asc     "\n\n\n\n        DRAGON/S GOLD\n\n\n",255
.loop:  call    scramble_rng
        call    print
        asc     "YOU HAVE -\n",255
        ld      hl,(gold)
        call    print_gold
        call    print
        asc     " BLOCKS OF GOLD\n\n",255
        call    print
        asc     "AHEAD OF YOU IS A ",255
        ld      a,3
        call    rnd_int
        ld      (ahead),a
        call    print_path
        call    print
        asc     "ON THE LEFT IS A ",255
        ld      a,3
        call    rnd_int
        ld      (left),a
        call    print_path
        call    print
        asc     "AND ON THE RIGHT IS A ",255
        ld      a,3
        call    rnd_int
        ld      (right),a
        call    print_path
        call    print
        asc     "\nWHICH WAY DO YOU WANT TO GO?\n\n"
        asc     "A - AHEAD\n"
        asc     "L - LEFT\n"
        asc     "R - RIGHT\n\n",255
.move:  call    get_key
        cp      38                      ; CODE "A"
        jr      nz,1F
        ld      a,(ahead)
        jr      .moved
1       cp      49                      ; CODE "L"
        jr      nz,1F
        ld      a,(left)
        jr      .moved
1       cp      55                      ; CODE "R"
        jr      nz,.move
        ld      a,(right)
.moved: ld      l,low proc_path_fns
        call    switch
        jp      .loop

print_path:
        ld      l,low print_path_fns
        jp      switch

escape: call    print
        asc     "\nYOU HAVE ESCAPED\nWITH ",255
        ld      hl,(gold)
        call    print_gold
        call    print
        asc     " GOLD BLOCKS\n",255
        ;; Fall through into abort

        ;; Restore the stack to program start, ignoring however
        ;; we got here
abort:  ld      sp,(top_sp)
        call    print
        asc     "\nPLAY AGAIN? (Y/N)\n",255
1       call    get_key
        cp      51                      ; CODE "N"
        jp      z,clear_kb
        cp      62                      ; CODE "Y"
        jr      nz,1B
        jp      main

        ;; A is selector, L is low byte of the path functions
switch: add     a
        add     l
        ld      l,a
        ld      h,high tables
        push    de
        ld      e,(hl)
        inc     hl
        ld      d,(hl)
        ex      de,hl
        pop     de
        jp      (hl)

print_door:
        call    print
        asc     "DOOR\n",255
        ret
print_tunnel:
        call    print
        asc     "TUNNEL\n",255
        ret
print_cave:
        call    print
        asc     "CAVE\n",255
        ret

proc_door:
        ld      a,4
        call    rnd_int
        ld      l,low proc_door_fns
        jr      switch

proc_tunnel:
        ld      a,20
        call    rnd_int
        cp      3
        jp      nc,escape
        ;; In BASIC, there was no message here. The player
        ;; deserves *something*, so...
        call    print
        asc     "\nTHE TUNNEL LEADS TO A NEW FORK\n\n",255
        ret

proc_cave:
        ld      a,3
        call    rnd_int
        ld      l,low proc_cave_fns
        jr      switch

door_locked:
        call    print
        asc     "IT IS LOCKED. MOVE ON\n",255
        ret

door_gold:
        ld      a,9
        call    rnd_int
        inc     a
        add     a,a
        push    af
        call    print
        asc     "IT WILL OPEN. THERE\nARE ",255
        pop     af
        ld      e,a
        ld      d,0
        ld      hl,(gold)
        add     hl,de
        jr      nc,1F
        ld      hl,$ffff
1       ld      (gold),hl
        ex      de,hl
        call    print_gold
        call    print
        asc     " GOLD BLOCKS IN HERE\n",255
        ret

door_lake:
        call    print
        asc     "THERE IS A LAKE HERE. YOU\n"
        asc     "CANNOT SEE THE FAR SIDE.\n"
        asc     "ARE YOU GOING TO TRY\n"
        asc     "AND CROSS IT? (Y/N)\n\n",255
1       call    get_key
        cp      51                      ; CODE "N"
        ret     z
        cp      62                      ; CODE "Y"
        jr      nz,1B
        ld      a,3
        call    rnd_int
        cp      2
        jp      z,escape
        call    print
        asc     "UNFORTUNATELY, YOU HAVE\nDROWNED...\n",255
        jp      abort

door_dragon:
        call    print
        asc     "\nTHIS ROOM CONTAINS A DRAGON\n"
        asc     "IT DEMANDS ",255
        ld      a,9
        call    rnd_int
        inc     a
        ld      l,a
        ld      h,0
        push    hl
        call    print_gold
        call    print
        asc     " GOLD BLOCKS\nOR IT WILL EAT YOU\n",255
        ;; We elide the STAND BY sequence which just removes the
        ;; numbers from the screen for us. It adds nothing and
        ;; is rude
        ld      hl,(gold)
        pop     de
        or      a
        sbc     hl,de
        ld      (gold),hl
        jr      c,.dead
        call    print
        asc     "\nYOU HAVE ENOUGH\n",255
        ret
.dead:  call    print
        asc     "\n...BUT YOU HAVEN/T GOT\nENOUGH...SO BYE BYE\n",255
        jp      abort

cave_empty:
        call    print
        asc     "THE CAVE IS EMPTY.\nMOVE ON\n",255
        ret

cave_gold:
        ld      a,10
        call    rnd_int
        inc     a
        add     a,a
        push    af
        call    print
        asc     "THERE ARE ",255
        pop     af
        ld      e,a
        ld      d,0
        ld      hl,(gold)
        add     hl,de
        jr      nc,1F
        ld      hl,$ffff
1       ld      (gold),hl
        ex      de,hl
        call    print_gold
        call    print
        asc     " GOLD BLOCKS\nHERE TO ADD TO YOUR STORE\n",255
        ret

cave_shaft:
        ld      a,10                    ; Saving throw
        call    rnd_int
        or      a
        jr      nz,.fall
        call    print
        asc     "\nTHERE ARE NOISES AHEAD\nDO YOU WANT TO INVESTIGATE?\n\n",255
1       call    get_key
        cp      51                      ; CODE "N"
        ret     z
        cp      62                      ; CODE "Y"
        jr      nz,1B
        jp      proc_cave
.fall:  ld      b,24
1       push    bc
        call    SCROLL
        pop     bc
        djnz    1B
        call    print
        asc     "OH NO\n",255
        ld      c,2
1       ld      b,c
        xor     a
2       rst     $10
        djnz    2B
        push    bc
        call    print
        db      $80,$80,$76,$ff
        pop     bc
        inc     c
        inc     c
        ld      a,32
        cp      c
        jr      nz,1B
        call    print
        asc     "\nIT IS A MINESHAFT...\nYOU ARE DEAD\n",255
        jp      abort

;;; ----------------------------------------------------------------------
;;;   print_gold: Prints the value in HL in decimal, times 50.
;;; ----------------------------------------------------------------------
print_gold:
        push    af
        push    hl
        xor     a                       ; Special-case 0 and 1
        cp      h
        jr      nz,.real
        cp      l
        jr      z,.zero
        inc     a
        cp      l
        jr      nz,.real
        scf
        jr      .one
.real:  srl     h
        rr      l
        push    af
        call    print_u16
        pop     af
.one:   ld      a,33                    ; CODE "5"
        jr      c,1F
        ld      a,28
1       rst     $10
.zero:  ld      a,28
        rst     $10
        pop     hl
        pop     af
        ret

;;; ----------------------------------------------------------------------
;;;   print: Display a string embedded in the code after the call. Code
;;;          255 ends the string.
;;;   TRASHES: AHL
;;; ----------------------------------------------------------------------
print:  pop     hl
        ld      a,(hl)
        inc     hl
        push    hl
        cp      $ff
        ret     z
        rst     $10
        cp      $76                     ; SCROLL on newline
        jr      nz,print
        call    SCROLL
        jr      print

;;; ----------------------------------------------------------------------
;;;   scramble_rng: Mix the framecount into the PRNG state.
;;; ----------------------------------------------------------------------
scramble_rng:
        push    af
        push    hl
        ld      a,(FRAMES)
        ld      hl,rnd_x
        add     (hl)
        jr      nz,1F
        inc     a
1       ld      (hl),a
        pop     hl
        pop     af
        ret

        include "xorshift.asm"

;;; ----------------------------------------------------------------------
;;;   HLxA: compute HL times A (unsigned) and return result in AHL.
;;;         Trashes BDE.
;;; ----------------------------------------------------------------------
HLxA:   ld      de,0
        ex      de,hl
        ld      b,8
1       add     hl,hl
        adc     a
        jr      nc,2F
        add     hl,de
        adc     0
2       djnz    1B
        ret

;;; ----------------------------------------------------------------------
;;;   rnd_int: Return a random integer in .A in range [0,.A].
;;; ----------------------------------------------------------------------
rnd_int:
        push    bc
        push    de
        push    hl
        push    af
        call    rnd
        pop     af
        call    HLxA
        pop     hl
        pop     de
        pop     bc
        ret

;;; ----------------------------------------------------------------------
;;;   clear_kb: wait for all keys to be released. Trashes all registers.
;;; ----------------------------------------------------------------------
clear_kb:
        call    rnd                     ; Scramble rng
        call    $02bb                   ; KEYBOARD
        inc     l
        jr      nz,clear_kb
        ret

;;; ----------------------------------------------------------------------
;;;   get_key: wait for keypress, return decoded charcode in .A.
;;;      Trashes all registers.
;;; ----------------------------------------------------------------------
get_key:
        call    clear_kb
1       call    rnd                     ; Scramble rng
        call    $02bb                   ; KEYBOARD
        inc     l
        jr      z,1B
        dec     l
        ld      b,h
        ld      c,l
        call    $07bd                   ; DECODE
        ld      a,(hl)
        ret


;;; ----------------------------------------------------------------------
;;;   print_u16: Print out the unsigned value in HL as decimal.
;;; ----------------------------------------------------------------------
print_u16:
        push    af
        push    bc
        push    de
        push    hl
        ;; First find the largest order of magnitude
        xor     a                       ; Are we < 255?
        cp      h
        jr      nz,.check100s
        ld      a,l
        cp      10                      ; Less than 10?
        jr      c,.ones
        cp      100                     ; Less than 100?
        jr      c,.tens
        jr      .hundreds               ; Otherwise only 100s
.check100s:
        ld      de,1000
        or      a
        sbc     hl,de
        push    af
        add     hl,de
        pop     af
        jr      c,.hundreds
        ld      de,10000
        sbc     hl,de                   ; Carry off already
        push    af
        add     hl,de
        pop     af
        jr      c,.thousands
        ;; Handle the 10,000s digit (DE already = 10,000 here)
        ld      a,27                    ; CODE "0" minus 1
        or      a                       ; clear carry
1       sbc     hl,de
        inc     a
        jr      nc,1B
        add     hl,de
        rst     $10
.thousands:
        ld      de,1000
        ld      a,27
        or      a
1       sbc     hl,de
        inc     a
        jr      nc,1B
        add     hl,de
        rst     $10
.hundreds:
        ld      de,100
        ld      a,27
        or      a
1       sbc     hl,de
        inc     a
        jr      nc,1B
        add     hl,de
        rst     $10
        ;; From here all math can be 8-bit
.tens:  ld      a,l
        ld      b,28
1       cp      10
        jr      c,2F
        sub     10
        inc     b
        jr      1B
2       ld      l,a
        ld      a,b
        rst     $10
.ones:  ld      a,28
        add     l
        rst     $10
        pop     hl
        pop     de
        pop     bc
        pop     af
        ret


