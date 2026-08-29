; RUBP v1 conformance harness for the MSX client's real Z80 codec.
; The codec is hardware-independent, so this test boots it in a minimal Z80
; tape image and captures results from RAM without requiring a proprietary BIOS.

        include "../src/buffers.asm"

CAP_HELLO  equ $c000
CAP_PLAY   equ $c040
CAP_DRAW   equ $c080
CAP_WELC   equ $c100
CAP_GS     equ $c110
CAP_START  equ $c130
CAP_DRAWN  equ $c160
CAP_DONE   equ $c0ff

CONN_STATE     equ $b000
CURRENT_TURN   equ $b001
DIRECTION      equ $b002
DISCARD_TOP    equ $b003
NOMINATED_SUIT equ $b004
DECK_COUNT     equ $b005
PENDING_DRAWS  equ $b006
PENDING_SKIPS  equ $b007
PLAYER_COUNT   equ $b008
MY_INDEX       equ $b009
GAME_OVER      equ $b00a
WINNER_INDEX   equ $b00b
OBSERVED_HASH  equ $b010
HASH_VALID     equ $b018
HAND_COUNT     equ $b019
CURSOR_POS     equ $b01a
SELECTED_LO    equ $b01b
SELECTED_HI    equ $b01c
PLAYER_ID_HI   equ $b020
PLAYER_ID_LO   equ $b021
GAME_ID_HI     equ $b022
GAME_ID_LO     equ $b023
SEQUENCE_HI    equ $b024
SEQUENCE_LO    equ $b025
PLAYER_COUNTS  equ $b030
MY_HAND        equ $b040
SERIAL_TX_BUF  equ $b080
SERIAL_RX_BUF  equ $b0c0

        org $8000
start:
        di
        call test_hello
        call test_play
        call test_draw
        call test_welcome
        call test_game_state
        call test_game_start
        call test_card_drawn
        ld a, $aa
        ld (CAP_DONE), a
park:
        jr park

test_hello:
        ld a, $00
        ld (SEQUENCE_HI), a
        ld a, $21
        ld (SEQUENCE_LO), a
        ld a, $ff
        ld (PLAYER_ID_HI), a
        ld (PLAYER_ID_LO), a
        ld a, $00
        ld (GAME_ID_HI), a
        ld a, $42
        ld (GAME_ID_LO), a
        ld hl, name_msx
        call rubp_send_hello
        ld hl, SERIAL_TX_BUF
        ld de, CAP_HELLO
        ld bc, 64
        ldir
        ret

test_play:
        call set_action_header
        ld a, $0e
        ld (MY_HAND), a
        ld a, 1
        ld (HAND_COUNT), a
        ld (SELECTED_LO), a
        ld hl, hash_play
        call load_hash
        ld a, $02
        call rubp_send_play_card
        ld hl, SERIAL_TX_BUF
        ld de, CAP_PLAY
        ld bc, 64
        ldir
        ret

test_draw:
        call set_action_header
        ld a, $23
        ld (SEQUENCE_LO), a
        ld hl, hash_draw
        call load_hash
        xor a
        call rubp_send_draw_card
        ld hl, SERIAL_TX_BUF
        ld de, CAP_DRAW
        ld bc, 64
        ldir
        ret

set_action_header:
        xor a
        ld (SEQUENCE_HI), a
        ld (PLAYER_ID_HI), a
        ld (GAME_ID_HI), a
        ld a, $22
        ld (SEQUENCE_LO), a
        ld a, $01
        ld (PLAYER_ID_LO), a
        ld a, $42
        ld (GAME_ID_LO), a
        ret

load_hash:
        ld de, OBSERVED_HASH
        ld bc, 8
        ldir
        ld a, 1
        ld (HASH_VALID), a
        ret

load_rx:
        ld de, SERIAL_RX_BUF
        ld bc, 64
        ldir
        ret

test_welcome:
        ld hl, welcome_msg
        call load_rx
        call rubp_parse_welcome
        ld a, (PLAYER_ID_HI)
        ld (CAP_WELC), a
        ld a, (PLAYER_ID_LO)
        ld (CAP_WELC+1), a
        ld a, (GAME_ID_HI)
        ld (CAP_WELC+2), a
        ld a, (GAME_ID_LO)
        ld (CAP_WELC+3), a
        ld a, (PLAYER_COUNT)
        ld (CAP_WELC+4), a
        ld a, (MY_INDEX)
        ld (CAP_WELC+5), a
        ld a, (CONN_STATE)
        ld (CAP_WELC+6), a
        ret

test_game_state:
        ld hl, game_state_msg
        call load_rx
        call rubp_parse_game_state
        ld a, (CURRENT_TURN)
        ld (CAP_GS), a
        ld a, (DIRECTION)
        ld (CAP_GS+1), a
        ld a, (DISCARD_TOP)
        ld (CAP_GS+2), a
        ld a, (NOMINATED_SUIT)
        ld (CAP_GS+3), a
        ld a, (PENDING_DRAWS)
        ld (CAP_GS+4), a
        ld a, (PENDING_SKIPS)
        ld (CAP_GS+5), a
        ld a, (DECK_COUNT)
        ld (CAP_GS+6), a
        ld hl, PLAYER_COUNTS
        ld de, CAP_GS+7
        ld bc, 8
        ldir
        ld a, (GAME_OVER)
        ld (CAP_GS+15), a
        ld a, (WINNER_INDEX)
        ld (CAP_GS+16), a
        ld hl, OBSERVED_HASH
        ld de, CAP_GS+17
        ld bc, 8
        ldir
        ld a, (HASH_VALID)
        ld (CAP_GS+25), a
        ret

test_game_start:
        ld hl, game_start_msg
        call load_rx
        call rubp_parse_game_start
        ld a, (HAND_COUNT)
        ld (CAP_START), a
        ld hl, MY_HAND
        ld de, CAP_START+1
        ld bc, 5
        ldir
        ret

test_card_drawn:
        ld hl, card_drawn_msg
        call load_rx
        call rubp_parse_card_drawn
        ld a, (HAND_COUNT)
        ld (CAP_DRAWN), a
        ld hl, MY_HAND
        ld de, CAP_DRAWN+1
        ld bc, 7
        ldir
        ret

net_send:
        ret
net_recv:
        ret

name_msx:  defb "MSX PLAYER", 0
hash_play: defb $11,$22,$33,$44,$55,$66,$77,$88
hash_draw: defb $88,$77,$66,$55,$44,$33,$22,$11
game_start_msg:
        defs 16, 0
        defb 5,$02,$03,$04,$05,$06
        defs 42, 0
card_drawn_msg:
        defs 16, 0
        defb 2,$07,$08
        defs 45, 0

        include "../src/rubp.asm"
        include "build/vectors.inc"
        end start
