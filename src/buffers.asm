; =============================================================================
; MSX CONSTANTS AND BUFFERS
; =============================================================================

; -----------------------------------------------------------------------------
; MSX BIOS Calls
; -----------------------------------------------------------------------------
CHPUT           equ     $00A2           ; Output character in A
CHGET           equ     $009F           ; Wait for key, return in A
CHSNS           equ     $009C           ; Check keyboard status
POSIT           equ     $00C6           ; Set cursor (H=X, L=Y, 1-based)
CLS             equ     $00C3           ; Clear screen
BEEP            equ     $00C0           ; Beep sound
INITXT          equ     $006C           ; Init text mode (SCREEN 0)
ERAFNK          equ     $00CC           ; Erase function key display

; -----------------------------------------------------------------------------
; MSX System Variables
; -----------------------------------------------------------------------------
LINL40          equ     $F3AE           ; Width for SCREEN 0 (40)
CRTCNT          equ     $F3B1           ; Number of lines on screen
CSRX            equ     $F3DC           ; Cursor X position
CSRY            equ     $F3DD           ; Cursor Y position

; -----------------------------------------------------------------------------
; Key Codes
; -----------------------------------------------------------------------------
KEY_LEFT        equ     $1D             ; Left arrow
KEY_RIGHT       equ     $1C             ; Right arrow
KEY_UP          equ     $1E             ; Up arrow
KEY_DOWN        equ     $1F             ; Down arrow
KEY_RETURN      equ     $0D             ; Return/Enter
KEY_SPACE       equ     $20             ; Space
KEY_ESC         equ     $1B             ; Escape
KEY_DELETE      equ     $7F             ; Delete
KEY_BACKSPACE   equ     $08             ; Backspace
KEY_D           equ     'D'             ; D key
KEY_d           equ     'd'             ; d key

; -----------------------------------------------------------------------------
; RUBP Protocol Constants
; -----------------------------------------------------------------------------
MAGIC_0         equ     'R'
MAGIC_1         equ     'A'
MAGIC_2         equ     'C'
MAGIC_3         equ     'H'
PROTOCOL_VER    equ     1

; Header offsets
HDR_MAGIC       equ     0               ; 4 bytes
HDR_VERSION     equ     4               ; 1 byte
HDR_TYPE        equ     5               ; 1 byte
HDR_FLAGS       equ     6               ; 1 byte
HDR_RESERVED    equ     7               ; 1 byte
HDR_SEQ         equ     8               ; 2 bytes
HDR_PLAYER_ID   equ     10              ; 2 bytes
HDR_GAME_ID     equ     12              ; 2 bytes
HDR_CHECKSUM    equ     14              ; 2 bytes
PAYLOAD_START   equ     16
PAYLOAD_SIZE    equ     48

; Message types
MSG_HELLO       equ     $01
MSG_WELCOME     equ     $02

; Platform ID (MSX = 0x0008)
PLATFORM_ID_HI  equ     $00
PLATFORM_ID_LO  equ     $08
MSG_GAME_START  equ     $10
MSG_GAME_STATE  equ     $11
MSG_GAME_END    equ     $12
MSG_PLAY_CARD   equ     $20
MSG_DRAW_CARD   equ     $21
MSG_NOMINATE    equ     $22

; -----------------------------------------------------------------------------
; Connection States
; -----------------------------------------------------------------------------
CONN_DISCONNECTED equ   0
CONN_HANDSHAKE    equ   1
CONN_WAITING      equ   2
CONN_PLAYING      equ   3

; -----------------------------------------------------------------------------
; Card Constants
; -----------------------------------------------------------------------------
SUIT_HEARTS     equ     0
SUIT_DIAMONDS   equ     1
SUIT_CLUBS      equ     2
SUIT_SPADES     equ     3

RANK_ACE        equ     1
RANK_JACK       equ     11
RANK_QUEEN      equ     12
RANK_KING       equ     13

; -----------------------------------------------------------------------------
; Screen Dimensions
; -----------------------------------------------------------------------------
SCREEN_WIDTH    equ     40
SCREEN_HEIGHT   equ     24
