; =============================================================================
; MSX CONNECTION MODULE
; =============================================================================

; -----------------------------------------------------------------------------
; Input IP address from user
; -----------------------------------------------------------------------------
input_ip_address:
        ld      h, 0
        ld      l, 22
        call    set_cursor

        ld      hl, iia_prompt
        call    print_string

        ld      hl, IP_INPUT_BUF
        ld      b, 30
        call    input_line

        ret

iia_prompt:
        defb    "HOST:PORT> ", 0

; -----------------------------------------------------------------------------
; Perform full connection sequence
; -----------------------------------------------------------------------------
do_connect:
        call    status_connecting

        call    net_init
        or      a
        jr      nz, dc_fail

        ld      hl, IP_INPUT_BUF
        call    net_connect
        or      a
        jr      nz, dc_fail

        ld      a, CONN_HANDSHAKE
        ld      (CONN_STATE), a

        call    status_handshake

        ld      hl, dc_name
        call    rubp_send_hello

        call    rubp_receive
        call    rubp_validate
        or      a
        jr      nz, dc_fail

        call    rubp_get_type
        cp      MSG_WELCOME
        jr      nz, dc_fail

        call    rubp_parse_welcome

        ld      a, CONN_WAITING
        ld      (CONN_STATE), a

        call    status_waiting

        xor     a
        ret

dc_fail:
        call    status_failed
        ld      a, 1
        ret

dc_name:
        defb    "MSX PLAYER", 0

; -----------------------------------------------------------------------------
; Wait for GAME_START message
; -----------------------------------------------------------------------------
wait_for_game:
wfg_loop:
        call    check_key
        cp      KEY_ESC
        jr      z, wfg_cancel

        call    rubp_receive
        call    rubp_validate
        or      a
        jr      nz, wfg_loop

        call    rubp_get_type

        cp      MSG_GAME_START
        jr      z, wfg_start

        cp      MSG_GAME_STATE
        jr      z, wfg_state

        jr      wfg_loop

wfg_start:
        call    rubp_parse_game_start
        ld      a, CONN_PLAYING
        ld      (CONN_STATE), a
        xor     a
        ret

wfg_state:
        call    rubp_parse_game_state
        ld      a, CONN_PLAYING
        ld      (CONN_STATE), a
        xor     a
        ret

wfg_cancel:
        ld      a, 1
        ret

; -----------------------------------------------------------------------------
; Status display helpers
; -----------------------------------------------------------------------------
status_connecting:
        ld      h, 0
        ld      l, 23
        call    set_cursor
        ld      hl, ss_con
        call    print_string
        ret

status_handshake:
        ld      h, 0
        ld      l, 23
        call    set_cursor
        ld      hl, ss_hs
        call    print_string
        ret

status_waiting:
        ld      h, 0
        ld      l, 23
        call    set_cursor
        ld      hl, ss_wt
        call    print_string
        ret

status_failed:
        ld      h, 0
        ld      l, 23
        call    set_cursor
        ld      hl, ss_fail
        call    print_string
        ret

ss_con:
        defb    "CONNECTING...                   ", 0
ss_hs:
        defb    "HANDSHAKING...                  ", 0
ss_wt:
        defb    "WAITING FOR GAME...             ", 0
ss_fail:
        defb    "CONNECTION FAILED               ", 0
