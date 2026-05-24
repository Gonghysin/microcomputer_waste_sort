$include (common.inc)

        PUBLIC NEXT_SEED, RAND10

RANDOM_SEG SEGMENT CODE
        RSEG RANDOM_SEG

; Update pseudo-random seed and return the new 8-bit seed in A.
NEXT_SEED:
        MOV A, SEED
        MOV B, #17
        MUL AB
        ADD A, #23
        MOV SEED, A
        MOV A, SEED
        RET

; Return a pseudo-random number in the range 0..9 in A.
RAND10:
        LCALL NEXT_SEED
        MOV B, #10
        DIV AB
        MOV A, B
        RET

        END
