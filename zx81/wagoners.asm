        org     $4090

        ;; ROM routines
CLS     equ     $0a2a
LOCADDR equ     $0918

        ;; System variables
D_FILE  equ     $400c
DF_SZ   equ     $4022
FRAMES  equ     $4034

        include "zx81text.asm"

        ;; Initialize game variables
        ld      a,20
        ld      (credit),a

        ;; Introduction
        call    print
        asc     "WAGONER\"S WALK - RULES:\n\n"
        asc     "YOU HAVE $20. YOU HAVE BEEN\n"
        asc     "INVITED TO A DAY AT THE RACES\n"
        asc     "-SO WATCH YOUR MONEY. THERE ARE\n"
        asc     "4 WAGONS IN THE RACE, ALL FROM A"
        asc     "NEARBY SCRAPYARD - SO THEY DO\n"
        asc     "TEND TO BE RATHER SLOW.\n\n"
        asc     "YOU ARE INVITED TO BET ON\n"
        asc     "ONE OF THEM TO WIN. FIRST,\n"
        asc     "HOWEVER, YOU MAY SEE THEM IN\nTHE PADDOCK."
        asc     "\n\nPRESS \"C\" TO CONTINUE",255
1       call    get_key
        cp      40                      ; CODE "C"
        jr      nz,1B
        ;; Paddock demo
        call    CLS
        call    print_at
        asc     33,17,"WAGON:",254,17,17,"DRIVER:",255
        ld      a,9
        ld      b,3
        call    char_bar_at
        dec     a
        inc     b
        call    char_bar_at
        ld      e,0                     ; E = Car index
1       ld      a,16
        sub     e
        ld      b,a
        ld      c,33
        push    bc
        call    LOCADDR
        ld      a,29
        add     e
        rst     $10
        pop     bc
        ld      c,17
        call    LOCADDR
        ld      a,e
        call    print_name
        ld      bc,0
        xor     a                       ; D = 31-(7*E)
        sub     e
        add     a
        add     a
        add     a
        add     e
        add     24
        ld      d,a
2       ld      a,4
        call    pause
        ld      a,e
        call    car_at
        inc     c
        ld      a,d
        cp      c
        jr      nz,2B
        inc     e
        ld      a,4
        cp      e
        jr      nz,1B

        ld      a,8
        ld      b,16
        call    char_bar_at
        call    print
        asc     "\n\nWHEN YOU HAVE SEEN ENOUGH OF\nTHEM, PRESS \"C\"",255
1       call    get_key
        cp      40                      ; CODE "C"
        jr      nz,1B
        ;; Main race loop
main:   call    CLS
        call    print
        asc     "ALRIGHT, YOU HAVE $",255
        ld      a,(credit)
        call    print_dec
        call    print
        asc     "\n\n -REMEMBER, THE WINNER PAYS AT 2"
        asc     "  TO 1 (+ A BONUS?); BUT IF YOU\n"
        asc     "  LOSE, YOUR STAKE IS DEDUCTED\n\n"
        asc     "PRESS THE NO. CORRESPONDING TO\n"
        asc     "THE WAGON YOU WISH TO BET ON",255
.pick:  call    get_key
        sub     29                      ; subtract code "1"
        cp      4                       ; result >= 4?
        jr      nc,.pick                ; if so, loop until 1-4 pushed
        ld      (pick),a
        push    af
        call    CLS
        call    print
        asc     "YOU BACKED WAGON ",255
        pop     af
        inc     a
        call    print_dec
        call    print
        asc     "\n\n- ",255
        ld      a,(pick)
        call    print_name
        call    print
        asc     " WILL BE PLEASED\n\nBUT HOW MUCH DO YOU WISH TO BET?"
        asc     "(LIMIT:$",255
        ld      a,(credit)
        cp      10
        jr      c,1F
        ld      a,10
1       ld      (limit),a
        call    print_dec
        call    print
        asc     ")\n\n- PRESS 1-",255
        ld      a,(limit)
        cp      10
        jr      nz,1F
        dec     a
1       call    print_dec
        call    print
        asc     " TO BET THAT AMOUNT",255
        ld      a,(limit)
        cp      10
        jr      nz,.bet
        call    print
        asc     "\n  OR 0 TO BET $10",255
.bet:   call    get_key
        sub     28                      ; Restrict to digit
        cp      10
        jr      nc,.bet
        or      a                       ; Turn '0' to 10
        jr      nz,1F
        ld      a,10
1       dec     a
        ld      hl,limit                ; Make sure we can afford it
        cp      (hl)
        jr      nc,.bet
        inc     a
        ld      (bet),a
.tune:  push    af
        xor     a
        ld      b,4
        call    char_bar_at
        call    char_bar
        call    char_bar
        call    char_bar
        call    char_bar
        call    print_at
        asc     33,20,"$",255
        pop     af
        call    print_dec
        call    print
        asc     " BETTED\n\n"
        asc     "THE RACE STARTS SHORTLY...\n"
        asc     "THE RACERS ARE TUNING UP\nTHEIR ENGINES...\n\n",255
        ld      a,8
        call    char_bar
        ld      a,$76
        rst     $10
        ld      a,100
        call    pause
        ld      b,4
1       push    bc
        call    print
        asc     "\nPHUT..",255
        ld      a,50
        call    pause
        pop     bc
        djnz    1B
        call    print
        asc     "\nBANGGGGG",255
        ld      a,50
        call    pause
        ;; Init race
        call    CLS
        call    scramble_rng
        xor     a
        ld      (carloc),a
        ld      (carloc+2),a
        ld      (carloc+4),a
        ld      (carloc+6),a
        ld      (timer),a
        call    print_at
        asc     33,14,"BONUS $",255
        call    rnd_5
        add     3
        ld      (bonus),a
        call    print_dec
        call    print
        asc     " IF YOUR WAGON WINS\nIN LESS THAN ",255
        call    rnd_20
        add     60
        ld      (time_goal),a
        call    print_dec
        call    print
        asc     " TIME UNITS",255
        ld      a,100
        call    pause
        ;; Draw track
        call    CLS
        ld      b,0
1       ld      a,9
        call    char_bar_at
        dec     a
        call    char_bar
        ld      a,5
        add     b
        ld      b,a
        cp      25
        jr      nz,1B
        ld      bc,$171a
1       push    bc
        push    bc
        call    LOCADDR
        ld      a,56                    ; CODE "S"
        rst     $10
        pop     bc
        ld      c,3
        call    LOCADDR
        ld      a,133                   ; CODE (Graphic 8)
        rst     $10
        ld      a,43                    ; CODE "F"
        rst     $10
        pop     bc                      ; restores C to $1A
        dec     b
        ld      a,2
        cp      b
        jr      nz,1B
        call    draw_cars
        call    print_at
        asc     33,24,"$",255
        ld      a,(bet)
        call    print_dec
        call    print
        asc     " ON ",255
        ld      a,(pick)
        push    af
        inc     a
        call    print_dec
        xor     a
        rst     $10
        pop     af
        call    print_name
        call    print_at
        asc     23,20,"GET READY",255
        ld      a,50
        call    pause
        call    print_at
        asc     19,20,"SET  ",255
        ld      a,50
        call    pause
        call    print_at
        asc     22,20,"O     ",255
        ld      a,50
        call    pause
        call    print_at
        asc     23,20,"  ",254,18,24,"TIME ",255
.race:  ld      bc,$180d
        call    LOCADDR
        ld      a,(timer)
        call    print_dec
        ld      h,high carloc
        call    rnd_4
        ld      (winner),a
        add     a
        add     low carloc
        ld      l,a
        jr      nc,1F
        inc     h
1       inc     (hl)
        call    draw_cars
        ld      a,(hl)
        cp      24
        jr      z,.goal
        ld      hl,timer
        inc     (hl)
        ld      a,4
        call    pause
        jr      .race
.goal:  ld      b,50
1       push    bc
        call    print_at
        zx81inverse
        asc     18,24,"A WINNER",255
        zx81text
        ld      a,3
        call    pause
        call    print_at
        asc     18,24,"A WINNER",255
        ld      a,3
        call    pause
        pop     bc
        djnz    1B
        ld      hl,DF_SZ
        ld      (hl),0
        ld      bc,$1821
        call    LOCADDR
        ld      b,23
        ld      a,6
1       call    char_bar
        djnz    1B
        call    print
        asc     "\nWINNER ",255
        ld      a,(winner)
        push    af
        inc     a
        call    print_dec
        xor     a
        rst     $10
        pop     af
        call    print_name
        call    print
        asc     "  TIME ",255
        ld      a,(timer)
        call    print_dec
        ld      a,150
        call    pause
        call    CLS
        ld      hl,DF_SZ
        ld      (hl),2
        ld      hl,winner
        ld      a,(pick)
        cp      (hl)
        jp      z,.won
        ;; Player lost
        call    print
        asc     "*********** YOU LOST ***********\n\n"
        asc     "YOU MUST PAY YOUR DEBT"
        asc     254,33,14,"YOU HAD:",254,17,14,"$",255
        ld      a,(credit)
        call    print_dec
        call    print
        asc     "\nYOU LOST:",254,17,13,"$",255
        ld      a,(bet)
        call    print_dec
        ld      a,(credit)
        ld      hl,bet
        sub     (hl)
        ld      (credit),a
        jp      .next
.won:   call    print
        asc     "*********** YOU WON ************\n\n"
        asc     "NOW YOU COLLECT YOUR WINNINGS"
        asc     254,33,14,"YOU HAD:",254,17,14,"$",255
        ld      a,(credit)
        call    print_dec
        call    print
        asc     "\nWIN AT 2 TO 1:",254,17,13,"$",255
        ld      a,(bet)
        add     a
        call    print_dec
        call    print
        asc     "\n+ STAKE:",254,17,12,"$",255
        ld      a,(bet)
        call    print_dec
        ld      hl,bet
        ld      a,(credit)
        add     (hl)
        add     (hl)
        add     (hl)
        ld      (credit),a
        ld      hl,time_goal
        ld      a,(timer)
        cp      (hl)
        jr      c,1F
        call    print
        asc     "\nNO TIME BONUS:  $0",255
        jr      .next
1       call    print
        asc     "\nTIME BONUS:",254,17,11,"$",255
        ld      a,(bonus)
        call    print_dec
        ld      hl,credit
        add     (hl)
        ld      (hl),a
.next:  call    print
        zx81inverse
        asc     "\n\nYOU NOW HAVE"
        zx81text
        asc     ":   $",255
        ld      a,(credit)
        call    print_dec
        ld      a,$76
        rst     $10
        rst     $10
        ld      a,(credit)
        or      a
        jp      z,.broke
        cp      100
        jp      nc,.rich
        ld      a,8
        call    char_bar
        call    print
        asc     "\n\nPRESS \"C\" TO PLAY AGAIN\n...OR \"S\" TO QUIT",255
1       call    get_key
        cp      a,56                    ; CODE "S"
        jr      z,.quit
        cp      a,40                    ; CODE "C"
        jr      nz,1B
        call    taunt
        call    print_at
        asc     33,9,"...BUT YOU DON\"T GET TO SEE\n"
        asc     "THEM IN THE PADDOCK THIS TIME",255
        ld      a,200
        call    pause
        jp      main
        ;; Player quit
.quit:  call    CLS
        ld      b,20
1       push    bc
        call    print
        asc     "CHICKEN....     ",255
        pop     bc
        djnz    1B
        ld      a,8
        ld      b,15
        call    char_bar_at
        ld      a,$76
        rst     $10
        rst     $10
        ld      a,(credit)
        cp      a,20
        jp      z,.even
        jr      nc,.up
        call    print
        asc     "- BUT YOU STILL OWE THE COMPUTER  $",255
        ld      a,20
        ld      hl,credit
        sub     a,(hl)
        call    print_dec
        jp      end
.up:    call    print
        asc     "- BUT YOU CAN FORFEIT YOUR $",255
        ld      a,(credit)
        sub     20
        call    print_dec
        call    print
        asc     "\n  PROFIT AS A TIP TO THE\n  COMPUTER",255
        jp      end
.even:  call    print
        asc     "\n- BUT YOU ONLY BROKE EVEN",255
        jp      end
        ;; Player is broke
.broke: call    print
        asc     "YOU ARE SHORT. REMEMBER YOU OWE "
        asc     "THE COMPUTER $20. YOU MAY LEAVE "
        asc     "AN I.O.U.",255
        jr      end
        ;; Player broke the bank
.rich:  call    print
        asc     "YOU HAVE EXCEEDED THE HOUSE\n"
        asc     "LIMITS OF $100 AND HAVE BEEN\n"
        asc     "FORCED TO RETIRE FROM THE GAME\n"
        asc     "WITH YOUR WEALTH\n"
        zx81inverse
        asc     "WILL YOU MARRY ME",255
        zx81text
        ;; End program
end:    call    clear_kb
        ret

;;; ----------------------------------------------------------------------
;;;   draw_cars: Draw all cars at their defined locations
;;; ----------------------------------------------------------------------
draw_cars:
        push    af
        push    bc
        push    hl
        xor     a
        ld      hl,carloc
1       ld      c,(hl)
        inc     hl
        ld      b,(hl)
        inc     hl
        call    car_at
        inc     a
        cp      4
        jr      nz,1B
        pop     hl
        pop     bc
        pop     af
        ret

;;; ----------------------------------------------------------------------
;;;  car_at: Draw car .A at row .B, column .C. (0,0 upper left corner)
;;; ----------------------------------------------------------------------
car_at: push    af
        push    bc
        push    de
        push    hl
        push    bc
        add     a
        add     a
        ld      de,.cname
        add     low .names
        ld      l,a
        ld      h,high .names
        jr      nc,1F
        inc     h
1       ld      bc,4
        ldir
        pop     bc
        ld      h,0
        ld      l,b
        ld      b,h
        ld      d,h
        ld      e,l
        add     hl,hl           ; HL = B * 33 + C + [D_FILE]
        add     hl,hl
        add     hl,hl
        add     hl,hl
        add     hl,hl
        add     hl,de
        add     hl,bc
        ld      de,(D_FILE)
        add     hl,de
        inc     hl
        ex      de,hl           ; Copy car data a line at a time direct to
        ld      hl,.car         ; screen memory
        ld      b,4
1       push    bc
        ld      bc,7
        ldir
        pop     bc
        ld      a,26
        add     e
        ld      e,a
        jr      nc,2F
        inc     d
2       djnz    1B
        pop     hl
        pop     de
        pop     bc
        pop     af
        ret

.car    db      0,128,128,128,128,0,0,0
.cname  db      175,128,128,128,132,131
        db      0,128,128,128,128,128,128
        db      9,9,52,9,9,52,9
        zx81inverse
.names  asc     "JIM JOE JACKJOHN"
        zx81text

;;; ----------------------------------------------------------------------
;;;   print_name: Prints driver name .A (0-3).
;;; ----------------------------------------------------------------------
print_name:
        push    af
        push    de
        push    hl
        ld      h,high .names
        add     a
        add     low .names
        ld      l,a
        jr      nc,1F
        inc     h
1       ld      e,(hl)
        inc     hl
        ld      d,(hl)
        ex      de,hl
        jp      (hl)
2       pop     hl
        pop     de
        pop     af
        ret
.names  dw      .n0,.n1,.n2,.n3
.n0:    call    print
        asc     "JIM",255
        jr      2B
.n1:    call    print
        asc     "JOE",255
        jr      2B
.n2:    call    print
        asc     "JACK",255
        jr      2B
.n3:    call    print
        asc     "JOHN",255
        jr      2B

;;; ----------------------------------------------------------------------
;;;   taunt: Taunts the player for continuing play.
;;; ----------------------------------------------------------------------
taunt:  push    af
        push    de
        push    hl
        call    CLS
        call    rnd_5
        ld      h,high .lines
        add     a
        add     low .lines
        ld      l,a
        jr      nc,1F
        inc     h
1       ld      e,(hl)
        inc     hl
        ld      d,(hl)
        ex      de,hl
        jp      (hl)
2       pop     hl
        pop     de
        pop     af
        ret
.lines: dw      .l0,.l1,.l2,.l3,.l4
.l0:    call    print
        asc     "GULLIBLE, AREN\"T YOU?",255
        jr      2B
.l1:    call    print
        asc     "FORTUNE FAVORS THE BRAVE",255
        jr      2B
.l2:    call    print
        asc     "O.K. -BUT YOU MUST RING HOME\n TO TELL YOUR HUSBAND/WIFE\n"
        asc     " /MOTHER",255
        jp      2B
.l3:    call    print
        asc     "TUT TUT - GAMBLING ADDICT, ARE\nYOU?",255
        jp      2B
.l4:    call    print
        asc     "OH WELL, I\"M GAME IF YOU ARE",255
        jp      2B

;;; ----------------------------------------------------------------------
;;;   print_dec: print the value in .A as an integer.
;;; ----------------------------------------------------------------------
print_dec:
        push    af
        push    bc
        cp      100
        jr      c,.tens
        ld      b,0
1       sub     100
        inc     b
        cp      100
        jr      nc,1B
        ld      c,a
        ld      a,b
        add     28
        rst     $10
        ld      a,c
.tens:  cp      10
        jr      c,.ones
        ld      b,0
1       sub     10
        inc     b
        cp      10
        jr      nc,1B
        ld      c,a
        ld      a,b
        add     28
        rst     $10
        ld      a,c
.ones:  add     28
        rst     $10
        pop     bc
        pop     af
        ret

;;; ----------------------------------------------------------------------
;;;   print_at, print: Display a string embedded in the code after the
;;;      call. Code 255 ends the string; code 254 is followed by a
;;;      location code for locaddr (33-x, 24-y). print_at opens with a
;;;      location code with no 254 prefix.
;;;   TRASHES: ABCHL
;;; ----------------------------------------------------------------------
print_at:
        pop     hl
        ld      c,(hl)
        inc     hl
        ld      b,(hl)
        inc     hl
        push    hl
        call    LOCADDR
print:  pop     hl
        ld      a,(hl)
        inc     hl
        push    hl
        cp      $ff
        ret     z
        cp      $fe
        jr      z,print_at
        rst     $10
        jr      print

;;; ----------------------------------------------------------------------
;;;   char_bar: Print 32 copies of character .A
;;;   char_bar_at: Print a row of character .A at row .B
;;;      (Translation notes from BASIC: B$ is char 8, C$ 9, X$ 6)
;;; ----------------------------------------------------------------------

char_bar_at:
        push    bc
        push    af
        ld      a,$18
        sub     b
        ld      b,a
        ld      c,33
        call    LOCADDR
        pop     af
        pop     bc
char_bar:
        push    bc
        ld      b,32
1       rst     $10
        djnz    1B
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
;;;   pause: wait .A frames.
;;; ----------------------------------------------------------------------
pause:  push    af
        push    bc
        push    hl
        ld      b,a
        ld      hl,FRAMES
1       ld      a,(hl)
2       cp      (hl)
        jr      z,2B
        djnz    1B
        pop     hl
        pop     bc
        pop     af
        ret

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
;;;   rnd_4, rnd_5, rnd_20: Return a random integer in A in range [0,n).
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

rnd_4:  ld      a,4
        jr      rnd_int
rnd_5:  ld      a,5
        jr      rnd_int
rnd_20: ld      a,20
        jr      rnd_int

;;; Game variables
carloc: db      0,2,0,7,0,12,0,17
credit: db      0
pick:   db      0
limit:  db      0
bet:    db      0
bonus:  db      0
time_goal:
        db      0
timer:  db      0
winner: db      0
