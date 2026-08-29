; RUBP v1 conformance harness for the MSX client's real Z80 codec.
; Boots as an MSX cartridge under freely redistributable C-BIOS and captures
; results from RAM, so CI exercises the intended machine without proprietary firmware.

        include "../src/buffers.asm"

CAP_HELLO  equ $c000
CAP_PLAY   equ $c040
CAP_DRAW   equ $c080
CAP_WELC   equ $c100
CAP_GS     equ $c110
CAP_START  equ $c130
CAP_DRAWN  equ $c160
CAP_DONE   equ $c0ff

CONN_STATE     equ $c200
CURRENT_TURN   equ $c201
DIRECTION      equ $c202
DISCARD_TOP    equ $c203
NOMINATED_SUIT equ $c204
DECK_COUNT     equ $c205
PENDING_DRAWS  equ $c206
PENDING_SKIPS  equ $c207
PLAYER_COUNT   equ $c208
MY_INDEX       equ $c209
GAME_OVER      equ $c20a
WINNER_INDEX   equ $c20b
OBSERVED_HASH  equ $c210
HASH_VALID     equ $c218
HAND_COUNT     equ $c219
CURSOR_POS     equ $c21a
SELECTED_LO    equ $c21b
SELECTED_HI    equ $c21c
PLAYER_ID_HI   equ $c220
PLAYER_ID_LO   equ $c221
GAME_ID_HI     equ $c222
GAME_ID_LO     equ $c223
SEQUENCE_HI    equ $c224
SEQUENCE_LO    equ $c225
RSP_COUNT      equ $c226
RSP_REMAINING  equ $c227
PLAYER_COUNTS  equ $c230
MY_HAND        equ $c240
SERIAL_TX_BUF  equ $c280
SERIAL_RX_BUF  equ $c2c0

        org $4000
        defb "AB"
        defw start                     ; cartridge initialisation entry
        defw 0,0,0                     ; statement, device, text handlers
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
        defs $c000-$, $ff              ; 32 KiB plain cartridge image
        end start
