; =============================================================================
; MSX DISPLAY MODULE
; =============================================================================

; -----------------------------------------------------------------------------
; Initialize display (40-column text mode)
; -----------------------------------------------------------------------------
display_init:
        call    INITXT                  ; SCREEN 0
        call    ERAFNK                  ; Hide function keys
        call    CLS                     ; Clear screen
        ret

; -----------------------------------------------------------------------------
; Set cursor position
; Input: H = column (0-39), L = row (0-23)
; -----------------------------------------------------------------------------
set_cursor:
        push    af
        inc     h                       ; BIOS uses 1-based
        inc     l
        call    POSIT
        pop     af
        ret

; -----------------------------------------------------------------------------
; Print character at cursor
; Input: A = character
; -----------------------------------------------------------------------------
print_char:
        push    bc
        push    de
        push    hl
        call    CHPUT
        pop     hl
        pop     de
        pop     bc
        ret

; -----------------------------------------------------------------------------
; Print null-terminated string
; Input: HL = string address
; -----------------------------------------------------------------------------
print_string:
        push    bc
        push    de
ps_loop:
        ld      a, (hl)
        or      a
        jr      z, ps_done
        call    CHPUT
        inc     hl
        jr      ps_loop
ps_done:
        pop     de
        pop     bc
        ret

; -----------------------------------------------------------------------------
; Clear a row
; Input: L = row number (0-23)
; -----------------------------------------------------------------------------
clear_row:
        ld      h, 0
        call    set_cursor
        ld      b, SCREEN_WIDTH
        ld      a, ' '
cr_loop:
        call    CHPUT
        djnz    cr_loop
        ret

; -----------------------------------------------------------------------------
; Draw horizontal border
; Input: L = row number (0-23)
; -----------------------------------------------------------------------------
draw_border:
        ld      h, 0
        call    set_cursor
        ld      b, SCREEN_WIDTH
        ld      a, '-'
db_loop:
        call    CHPUT
        djnz    db_loop
        ret

; -----------------------------------------------------------------------------
; Print a card (2 characters: rank + suit)
; Input: A = card byte (high nibble = suit, low nibble = rank)
; -----------------------------------------------------------------------------
print_card:
        push    bc
        push    de
        push    hl

        ld      c, a                    ; Save card

        ; Print rank
        and     $0F
        ld      hl, rank_chars
        add     a, l
        ld      l, a
        jr      nc, pc_no_carry1
        inc     h
pc_no_carry1:
        ld      a, (hl)
        call    CHPUT

        ; Print suit
        ld      a, c
        rrca
        rrca
        rrca
        rrca
        and     $03
        ld      hl, suit_chars
        add     a, l
        ld      l, a
        jr      nc, pc_no_carry2
        inc     h
pc_no_carry2:
        ld      a, (hl)
        call    CHPUT

        pop     hl
        pop     de
        pop     bc
        ret

rank_chars:
        defb    "?A23456789TJQK"

suit_chars:
        defb    "HDCS"                  ; Hearts, Diamonds, Clubs, Spades
