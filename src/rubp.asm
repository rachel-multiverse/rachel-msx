; =============================================================================
; RUBP V1 PROTOCOL MODULE - MSX
; =============================================================================

; Build and clear a canonical 64-byte RUBP message. Input: A = message type.
rubp_init_header:
        push    af
        ld      hl, SERIAL_TX_BUF
        ld      de, SERIAL_TX_BUF + 1
        ld      bc, 63
        ld      (hl), 0
        ldir
        ld      hl, SERIAL_TX_BUF
        ld      (hl), 'R'
        inc     hl
        ld      (hl), 'A'
        inc     hl
        ld      (hl), 'C'
        inc     hl
        ld      (hl), 'H'
        ld      a, PROTOCOL_VER
        ld      (SERIAL_TX_BUF + HDR_VERSION), a
        pop     af
        ld      (SERIAL_TX_BUF + HDR_TYPE), a
        ld      a, (SEQUENCE_HI)
        ld      (SERIAL_TX_BUF + HDR_SEQ), a
        ld      a, (SEQUENCE_LO)
        ld      (SERIAL_TX_BUF + HDR_SEQ + 1), a
        ld      hl, SEQUENCE_LO
        inc     (hl)
        jr      nz, rih_sequence_done
        ld      hl, SEQUENCE_HI
        inc     (hl)
rih_sequence_done:
        ld      a, (PLAYER_ID_HI)
        ld      (SERIAL_TX_BUF + HDR_PLAYER_ID), a
        ld      a, (PLAYER_ID_LO)
        ld      (SERIAL_TX_BUF + HDR_PLAYER_ID + 1), a
        ld      a, (GAME_ID_HI)
        ld      (SERIAL_TX_BUF + HDR_GAME_ID), a
        ld      a, (GAME_ID_LO)
        ld      (SERIAL_TX_BUF + HDR_GAME_ID + 1), a
        ret

; Input: HL = null-terminated player name (maximum 16 bytes).
rubp_send_hello:
        push    hl
        ld      a, MSG_HELLO
        call    rubp_init_header
        pop     hl
        ld      de, SERIAL_TX_BUF + PAYLOAD_START
        ld      b, 16
rsh_copy:
        ld      a, (hl)
        or      a
        jr      z, rsh_name_done
        ld      (de), a
        inc     hl
        inc     de
        djnz    rsh_copy
rsh_name_done:
        ld      a, PLATFORM_ID_HI
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 16), a
        ld      a, PLATFORM_ID_LO
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 17), a
        ld      a, SPEC_VERSION_HI
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 18), a
        ld      a, SPEC_VERSION_LO
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 19), a
        call    net_send
        ret

; Input: A = nominated suit ($FF if none).
rubp_send_play_card:
        push    af
        ld      a, MSG_PLAY_CARD
        call    rubp_init_header
        ld      hl, MY_HAND
        ld      de, SERIAL_TX_BUF + PAYLOAD_START + 1
        ld      a, (SELECTED_LO)
        ld      c, a
        ld      a, (SELECTED_HI)
        ld      b, a
        ld      a, (HAND_COUNT)
        ld      (rsp_remaining), a
        xor     a
        ld      (rsp_count), a
rsp_loop:
        ld      a, (rsp_remaining)
        or      a
        jr      z, rsp_done
        bit     0, c
        jr      z, rsp_next
        ld      a, (hl)
        ld      (de), a
        inc     de
        ld      a, (rsp_count)
        inc     a
        ld      (rsp_count), a
rsp_next:
        inc     hl
        srl     b
        rr      c
        ld      a, (rsp_remaining)
        dec     a
        ld      (rsp_remaining), a
        jr      rsp_loop
rsp_done:
        ld      a, (rsp_count)
        ld      (SERIAL_TX_BUF + PAYLOAD_START), a
        pop     af
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 33), a
        ld      a, SPEC_VERSION_HI
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 34), a
        ld      a, SPEC_VERSION_LO
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 35), a
        ld      hl, SERIAL_TX_BUF + PAYLOAD_START + 36
        call    write_obs_hash
        call    net_send
        ret
rsp_count:      defb    0
rsp_remaining:  defb    0

; Return the number of set bits in SELECTED_LO/HI in A.
count_selected:
        ld      a, (SELECTED_LO)
        ld      c, a
        ld      a, (SELECTED_HI)
        ld      b, a
        ld      d, 16
        ld      e, 0
rcs_loop:
        srl     b
        rr      c
        jr      nc, rcs_next
        inc     e
rcs_next:
        dec     d
        jr      nz, rcs_loop
        ld      a, e
        ret

; Input: A = reason (0 cannot play, 1 attack penalty). Count is one.
rubp_send_draw_card:
        push    af
        ld      a, MSG_DRAW_CARD
        call    rubp_init_header
        pop     af
        ld      (SERIAL_TX_BUF + PAYLOAD_START), a
        ld      a, 1
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 1), a
        ld      a, SPEC_VERSION_HI
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 2), a
        ld      a, SPEC_VERSION_LO
        ld      (SERIAL_TX_BUF + PAYLOAD_START + 3), a
        ld      hl, SERIAL_TX_BUF + PAYLOAD_START + 4
        call    write_obs_hash
        call    net_send
        ret

; Input: HL = flags byte, followed by eight hash bytes.
write_obs_hash:
        ld      a, (HASH_VALID)
        or      a
        ret     z
        ld      (hl), 1
        inc     hl
        ex      de, hl
        ld      hl, OBSERVED_HASH
        ld      bc, 8
        ldir
        ret

rubp_receive:
        call    net_recv
        ret

; Returns A=0 for a valid v1 header, A=1 otherwise.
rubp_validate:
        ld      hl, SERIAL_RX_BUF
        ld      a, (hl)
        cp      'R'
        jr      nz, rv_invalid
        inc     hl
        ld      a, (hl)
        cp      'A'
        jr      nz, rv_invalid
        inc     hl
        ld      a, (hl)
        cp      'C'
        jr      nz, rv_invalid
        inc     hl
        ld      a, (hl)
        cp      'H'
        jr      nz, rv_invalid
        ld      a, (SERIAL_RX_BUF + HDR_VERSION)
        cp      PROTOCOL_VER
        jr      nz, rv_invalid
        xor     a
        ret
rv_invalid:
        ld      a, 1
        ret

rubp_get_type:
        ld      a, (SERIAL_RX_BUF + HDR_TYPE)
        ret

rubp_parse_welcome:
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START)
        ld      (PLAYER_ID_HI), a
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 1)
        ld      (PLAYER_ID_LO), a
        ld      (MY_INDEX), a           ; player IDs are allocated in seat order
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 2)
        ld      (GAME_ID_HI), a
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 3)
        ld      (GAME_ID_LO), a
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 4)
        ld      (PLAYER_COUNT), a
        ld      a, CONN_WAITING
        ld      (CONN_STATE), a
        ret

; GAME_START and CARD_DRAWN share CardCount@0, Cards@1.
rubp_parse_game_start:
        xor     a
        ld      (CURSOR_POS), a
        ld      (SELECTED_LO), a
        ld      (SELECTED_HI), a
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START)
        ld      (HAND_COUNT), a
        ld      b, a
        ld      hl, SERIAL_RX_BUF + PAYLOAD_START + 1
        ld      de, MY_HAND
rpgs_copy:
        ld      a, b
        or      a
        ret     z
        ld      a, (hl)
        ld      (de), a
        inc     hl
        inc     de
        djnz    rpgs_copy
        ret

rubp_parse_card_drawn:
        ld      a, (HAND_COUNT)
        ld      e, a
        ld      d, 0
        ld      hl, MY_HAND
        add     hl, de
        ex      de, hl
        ld      hl, SERIAL_RX_BUF + PAYLOAD_START + 1
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START)
        ld      b, a
        ld      c, a
rpcd_copy:
        ld      a, b
        or      a
        jr      z, rpcd_done
        ld      a, (hl)
        ld      (de), a
        inc     hl
        inc     de
        djnz    rpcd_copy
rpcd_done:
        ld      a, (HAND_COUNT)
        add     a, c
        ld      (HAND_COUNT), a
        ret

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
        ld      (PENDING_DRAWS), a
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 5)
        ld      (PENDING_SKIPS), a
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 6)
        ld      (DECK_COUNT), a
        ld      hl, SERIAL_RX_BUF + PAYLOAD_START + 7
        ld      de, PLAYER_COUNTS
        ld      bc, 8
        ldir
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 15)
        ld      (GAME_OVER), a
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 16)
        ld      (WINNER_INDEX), a
        xor     a
        ld      (HASH_VALID), a
        ld      a, (SERIAL_RX_BUF + PAYLOAD_START + 23)
        and     1
        ret     z
        ld      hl, SERIAL_RX_BUF + PAYLOAD_START + 24
        ld      de, OBSERVED_HASH
        ld      bc, 8
        ldir
        ld      a, 1
        ld      (HASH_VALID), a
        ret
