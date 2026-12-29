rnd:    ;; t = x ^ (x << 5)  [t = DE]
        defb    $11             ; LD DE, **
rnd_x:  defw    $0001
        ld      a,e
        ld      c,d
        ld      b,5
1       sla     a
        rl      d
        djnz    1B
        xor     a,e
        ld      e,a
        ld      a,c
        xor     a,d
        ld      d,a
        ;; t ^= t >> 3  [t = DE]  [A is already D]
        ld      c,e
        ld      b,3
1       srl     a
        rr      e
        djnz    1B
        xor     a,d
        ld      d,a
        ld      a,c
        xor     a,e
        ld      e,a
        ;; x = y        [t = DE, y = HL]
        defb    $21             ; LD HL, **
rnd_y:  defw    $0001
        ld      (rnd_x),hl
        ;; y ^= (y >> 1) ^ t [t = DE, y = HL]
        ld      a,h
        ld      c,l
        srl     a
        rr      l
        xor     a,h
        xor     a,d
        ld      h,a
        ld      a,l
        xor     a,c
        xor     a,e
        ld      l,a
        ;; Store out y
        ld      (rnd_y),hl
        ;; return y (still in HL)
        ret
