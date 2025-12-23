; =============================================================================
; RUBP PROTOCOL MODULE - MSX
; =============================================================================

; -----------------------------------------------------------------------------
; Initialize message header in TX buffer
; Input: A = message type
; -----------------------------------------------------------------------------
rubp_init_header:
        ld      (rih_type), a

        ld      hl, SERIAL_TX_BUF
        ld      a, MAGIC_0
        ld      (hl), a
        inc     hl
        ld      a, MAGIC_1
        ld      (hl), a
        inc     hl
        ld      a, MAGIC_2
        ld      (hl), a
        inc     hl
        ld      a, MAGIC_3
        ld      (hl), a

        ld      a, PROTOCOL_VER
        ld      (SERIAL_TX_BUF + HDR_VERSION), a

        ld      a, (rih_type)
        ld      (SERIAL_TX_BUF + HDR_TYPE), a

        xor     a
        ld      (SERIAL_TX_BUF + HDR_FLAGS), a
        ld      (SERIAL_TX_BUF + HDR_RESERVED), a

        ld      a, (SEQUENCE_HI)
        ld      (SERIAL_TX_BUF + HDR_SEQ), a
        ld      a, (SEQUENCE_LO)
        ld      (SERIAL_TX_BUF + HDR_SEQ + 1), a

        ; Increment sequence
        ld      hl, SEQUENCE_LO
        inc     (hl)
        jr      nz, rih_no_carry
        ld      hl, SEQUENCE_HI
        inc     (hl)
rih_no_carry:

        ld      a, (PLAYER_ID_HI)
        ld      (SERIAL_TX_BUF + HDR_PLAYER_ID), a
        ld      a, (PLAYER_ID_LO)
        ld      (SERIAL_TX_BUF + HDR_PLAYER_ID + 1), a

        ld      a, (GAME_ID_HI)
        ld      (SERIAL_TX_BUF + HDR_GAME_ID), a
        ld      a, (GAME_ID_LO)
        ld      (SERIAL_TX_BUF + HDR_GAME_ID + 1), a

        ; Clear payload
        ld      hl, SERIAL_TX_BUF + PAYLOAD_START
        ld      b, PAYLOAD_SIZE
        xor     a
rih_clear:
        ld      (hl), a
        inc     hl
        djnz    rih_clear

        ret

rih_type:
        defb    0

; -----------------------------------------------------------------------------
; Calculate and set checksum
; -----------------------------------------------------------------------------
rubp_set_checksum:
        ld      hl, SERIAL_TX_BUF
        ld      bc, 0                   ; Checksum accumulator
        ld      d, 14                   ; Bytes before checksum

rsc_loop1:
        ld      a, (hl)
        add     a, c
        ld      c, a
        jr      nc, rsc_nc1
        inc     b
rsc_nc1:
        inc     hl
        dec     d
        jr      nz, rsc_loop1

        ld      hl, SERIAL_TX_BUF + PAYLOAD_START
        ld      d, PAYLOAD_SIZE

rsc_loop2:
        ld      a, (hl)
        add     a, c
        ld      c, a
        jr      nc, rsc_nc2
        inc     b
rsc_nc2:
        inc     hl
        dec     d
        jr      nz, rsc_loop2

        ld      a, b
        ld      (SERIAL_TX_BUF + HDR_CHECKSUM), a
        ld      a, c
        ld      (SERIAL_TX_BUF + HDR_CHECKSUM + 1), a

        ret

; -----------------------------------------------------------------------------
; Send HELLO message with player name and platform ID
; Input: HL = player name address
; -----------------------------------------------------------------------------
rubp_send_hello:
        push    hl

        ld      a, MSG_HELLO
        call    rubp_init_header

        pop     hl
        ld      de, SERIAL_TX_BUF + PAYLOAD_START
        ld      b, 16                   ; Max name length

rsh_copy:
        ld      a, (hl)
        or      a
        jr      z, rsh_name_done
        ld      (de), a
        inc     hl
        inc     de
        djnz    rsh_copy

rsh_name_done:
        ; Platform ID at payload bytes 16-17 (big-endian)
        ; MSX = 0x0008
        ld      a, PLATFORM_ID_HI
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 16), a
        ld      a, PLATFORM_ID_LO
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 17), a

        call    rubp_set_checksum
        call    net_send
        ret

; -----------------------------------------------------------------------------
; Send PLAY_CARD message
; Input: A = nominated suit ($FF if none)
; -----------------------------------------------------------------------------
rubp_send_play_card:
        ld      (rsp_suit), a

        ld      a, MSG_PLAY_CARD
        call    rubp_init_header

        call    count_selected
        ld      (SERIAL_TX_BUF + PAYLOAD_START), a

        ld      a, (rsp_suit)
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 1), a

        ; Copy selected cards
        ld      a, (SELECTED_LO)
        ld      c, a
        ld      a, (SELECTED_HI)
        ld      b, a
        ld      hl, MY_HAND
        ld      de, SERIAL_TX_BUF + PAYLOAD_START + 2
        ld      a, (HAND_COUNT)
        or      a
        jr      z, rsp_done

        push    af                      ; Save count

rsp_loop:
        ld      a, c
        and     1
        jr      z, rsp_next

        ld      a, (hl)
        ld      (de), a
        inc     de

rsp_next:
        srl     b
        rr      c
        inc     hl
        pop     af
        dec     a
        push    af
        jr      nz, rsp_loop

        pop     af

rsp_done:
        call    rubp_set_checksum
        call    net_send
        ret

rsp_suit:
        defb    0

; -----------------------------------------------------------------------------
; Count set bits in SELECTED_LO/HI
; Returns: A = count
; -----------------------------------------------------------------------------
count_selected:
        ld      a, (SELECTED_LO)
        ld      c, a
        ld      a, (SELECTED_HI)
        ld      b, a
        ld      e, 0                    ; Counter
        ld      d, 16                   ; Bits to check

cs_loop:
        srl     b
        rr      c
        jr      nc, cs_skip
        inc     e
cs_skip:
        dec     d
        jr      nz, cs_loop

        ld      a, e
        ret

; -----------------------------------------------------------------------------
; Send DRAW_CARD message
; Input: A = number of cards to draw
; -----------------------------------------------------------------------------
rubp_send_draw_card:
        ld      (rsd_count), a

        ld      a, MSG_DRAW_CARD
        call    rubp_init_header

        ld      a, (rsd_count)
        ld      (SERIAL_TX_BUF + PAYLOAD_START), a

        call    rubp_set_checksum
        call    net_send
        ret

rsd_count:
        defb    0

; -----------------------------------------------------------------------------
; Receive a message into RX buffer
; -----------------------------------------------------------------------------
rubp_receive:
        call    net_recv
        ret

; -----------------------------------------------------------------------------
; Validate received message
; Returns: A = 0 if valid, non-zero if invalid
; -----------------------------------------------------------------------------
rubp_validate:
        ld      a, (SERIAL_RX_BUF)
        cp      MAGIC_0
        jr      nz, rv_invalid
        ld      a, (SERIAL_RX_BUF + 1)
        cp      MAGIC_1
        jr      nz, rv_invalid
        ld      a, (SERIAL_RX_BUF + 2)
        cp      MAGIC_2
        jr      nz, rv_invalid
        ld      a, (SERIAL_RX_BUF + 3)
        cp      MAGIC_3
        jr      nz, rv_invalid

        ld      a, (SERIAL_RX_BUF + HDR_VERSION)
        cp      PROTOCOL_VER
        jr      nz, rv_invalid

        xor     a
        ret

rv_invalid:
        ld      a, 1
        ret

; -----------------------------------------------------------------------------
; Get message type
; Returns: A = message type
; -----------------------------------------------------------------------------
rubp_get_type:
        ld      a, (SERIAL_RX_BUF + HDR_TYPE)
        ret

; -----------------------------------------------------------------------------
; Parse WELCOME message
; -----------------------------------------------------------------------------
rubp_parse_welcome:
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 1)
        ld      (PLAYER_ID_LO), a
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START)
        ld      (PLAYER_ID_HI), a

        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 2)
        ld      (MY_INDEX), a

        ret

; -----------------------------------------------------------------------------
; Parse GAME_START message
; -----------------------------------------------------------------------------
rubp_parse_game_start:
        ld      a, (SERIAL_RX_BUF + HDR_GAME_ID + 1)
        ld      (GAME_ID_LO), a
        ld      a, (SERIAL_RX_BUF + HDR_GAME_ID)
        ld      (GAME_ID_HI), a

        ld      a, (SERIAL_RX_BUF + PAYLOAD_START)
        ld      (PLAYER_COUNT), a

        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 1)
        ld      (CURRENT_TURN), a

        ret

; -----------------------------------------------------------------------------
; Parse GAME_STATE message
; -----------------------------------------------------------------------------
rubp_parse_game_state:
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START)
        ld      (CURRENT_TURN), a

        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 1)
        ld      (DIRECTION), a

        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 2)
        ld      (DISCARD_TOP), a

        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 3)
        ld      (NOMINATED_SUIT), a

        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 4)
        ld      (DECK_COUNT), a

        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 5)
        ld      (PENDING_DRAWS), a

        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 6)
        ld      (PENDING_SKIPS), a

        ; Copy player counts
        ld      hl, SERIAL_RX_BUF + PAYLOAD_START + 8
        ld      de, PLAYER_COUNTS
        ld      bc, 8
        ldir

        ; Copy hand
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 7)
        ld      (HAND_COUNT), a

        or      a
        ret     z

        ld      b, a
        ld      hl, SERIAL_RX_BUF + PAYLOAD_START + 16
        ld      de, MY_HAND
pgs_hand:
        ld      a, (hl)
        ld      (de), a
        inc     hl
        inc     de
        djnz    pgs_hand

        ret
