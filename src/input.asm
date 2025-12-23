; =============================================================================
; MSX INPUT MODULE
; =============================================================================

; -----------------------------------------------------------------------------
; Wait for any key press (blocking)
; Returns: A = key code
; -----------------------------------------------------------------------------
wait_key:
        call    CHGET                   ; BIOS waits for key
        ret

; -----------------------------------------------------------------------------
; Check for key (non-blocking)
; Returns: A = key if pressed, 0 if no key
; -----------------------------------------------------------------------------
check_key:
        call    CHSNS                   ; Check keyboard status
        ret     z                       ; Return 0 if no key
        call    CHGET                   ; Get the key
        ret

; -----------------------------------------------------------------------------
; Input a line of text
; Input: HL = buffer address, B = max length
; Returns: A = length entered
; -----------------------------------------------------------------------------
input_line:
        push    hl
        ld      c, 0                    ; Current length

il_loop:
        call    wait_key

        cp      KEY_RETURN
        jr      z, il_done

        cp      KEY_BACKSPACE
        jr      z, il_delete
        cp      KEY_DELETE
        jr      z, il_delete

        ; Check if room for more
        ld      a, c
        cp      b
        jr      nc, il_loop             ; At max, ignore

        ; Filter printable characters
        call    CHGET
        ld      a, (hl)
il_check_key:
        call    wait_key
        cp      ' '
        jr      c, il_loop              ; Non-printable
        cp      $7F
        jr      nc, il_loop             ; Non-printable

        ; Store and echo
        ld      (hl), a
        inc     hl
        inc     c
        call    CHPUT
        jr      il_loop

il_delete:
        ld      a, c
        or      a
        jr      z, il_loop              ; Nothing to delete

        dec     hl
        dec     c

        ; Backspace on screen
        ld      a, KEY_BACKSPACE
        call    CHPUT
        ld      a, ' '
        call    CHPUT
        ld      a, KEY_BACKSPACE
        call    CHPUT

        jr      il_loop

il_done:
        xor     a
        ld      (hl), a                 ; Null terminate
        ld      a, c                    ; Return length
        pop     hl
        ret
