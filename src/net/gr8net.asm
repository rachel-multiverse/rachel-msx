; =============================================================================
; GR8NET UNAPI NETWORK DRIVER - MSX
; =============================================================================

; -----------------------------------------------------------------------------
; UNAPI Constants
; -----------------------------------------------------------------------------
EXTBIO          equ     $FFCA           ; Extended BIOS call
CALSLT          equ     $001C           ; Inter-slot call
UNAPI_ARG       equ     $F847           ; Discovery identifier buffer

; UNAPI Functions
UNAPI_GET_INFO  equ     0
TCPIP_GET_CAPAB equ     1
TCP_OPEN        equ     13
TCP_CLOSE       equ     14
TCP_ABORT       equ     15
TCP_STATE       equ     16
TCP_SEND        equ     17
TCP_RCV         equ     18

; TCP States
TCP_ST_CLOSED   equ     0
TCP_ST_ESTABLISHED equ  4

; -----------------------------------------------------------------------------
; UNAPI Variables
; -----------------------------------------------------------------------------
unapi_slot:     defb    0               ; Slot with UNAPI implementation
unapi_seg:      defb    0               ; Segment (for MegaRAM)
unapi_entry:    defw    0               ; Implementation entry point
tcp_conn:       defb    0               ; TCP connection number

; Destination IP and port (parsed from input)
dest_ip:        defs    4, 0
dest_port:      defw    0
tcp_open_params:
        defs    4, 0                    ; Remote IP
        defw    0                       ; Remote port
        defw    $FFFF                   ; Random local port
        defw    0                       ; Default user timeout
        defb    0                       ; Active, transient, plain TCP

; -----------------------------------------------------------------------------
; Initialize network
; Returns: A = 0 on success, 1 on error
; -----------------------------------------------------------------------------
net_init:
        ; UNAPI discovery requires the identifier in the system ARG area.
        ld      hl, unapi_id
        ld      de, UNAPI_ARG
        ld      bc, 7                   ; "TCP/IP", NUL
        ldir

        xor     a                       ; Count implementations
        ld      b, a
        ld      de, $2222
        call    EXTBIO
        ld      a, b
        or      a
        jr      z, ni_error

        ld      a, 1                    ; Retrieve first implementation
        ld      de, $2222
        call    EXTBIO
        ld      (unapi_slot), a
        ld      a, b
        ld      (unapi_seg), a
        ld      (unapi_entry), hl

        ; GR8NET is ROM based (or may expose a page-3 entry). A mapped-RAM
        ; implementation needs the UNAPI RAM helper and is not GR8NET.
        ld      a, h
        cp      $C0
        jr      nc, ni_found
        ld      a, b
        cp      $FF
        jr      nz, ni_error

ni_found:
        ld      a, TCPIP_GET_CAPAB
        ld      b, 1                    ; Basic capability flags
        call    unapi_call
        or      a
        jr      nz, ni_error
        bit     3, l                    ; Active TCP connections supported
        jr      z, ni_error

        xor     a
        ret

ni_error:
        ld      a, 1
        ret

unapi_id:
        defb    "TCP/IP", 0

prepare_open_params:
        ld      hl, dest_ip
        ld      de, tcp_open_params
        ld      bc, 4
        ldir
        ld      hl, (dest_port)
        ld      (tcp_open_params + 4), hl
        ret

; -----------------------------------------------------------------------------
; Connect to remote host
; Input: HL = host:port string
; Returns: A = 0 on success, 1 on error
; -----------------------------------------------------------------------------
net_connect:
        ; Parse IP:port string
        call    parse_address
        or      a
        jr      nz, nc_error
        call    prepare_open_params

        ; Open TCP connection
        ld      a, TCP_OPEN
        ld      hl, tcp_open_params
        call    unapi_call
        or      a
        jr      nz, nc_error

        ; Store connection number
        ld      a, b
        ld      (tcp_conn), a

        ; Wait for connection established
nc_wait:
        ld      a, TCP_STATE
        push    af
        ld      a, (tcp_conn)
        ld      b, a
        ld      hl, 0                   ; Connection details not required
        pop     af
        call    unapi_call
        or      a                       ; A is the error code
        jr      nz, nc_error
        ld      a, b                    ; B is the connection state
        cp      TCP_ST_ESTABLISHED
        jr      z, nc_success
        cp      2                       ; SYN-SENT is the only wait state
        jr      nz, nc_error

        ; Brief delay then retry
        ld      b, 100
nc_delay:
        djnz    nc_delay
        jr      nc_wait

nc_success:
        xor     a
        ret

nc_error:
        ld      a, 1
        ret

; -----------------------------------------------------------------------------
; Parse address string "x.x.x.x:port"
; Input: HL = string address
; Returns: A = 0 on success, fills dest_ip and dest_port
; -----------------------------------------------------------------------------
parse_address:
        ld      de, dest_ip
        ld      b, 4                    ; 4 octets

pa_octet:
        push    bc
        ld      c, 0                    ; Current value

pa_digit:
        ld      a, (hl)
        cp      '.'
        jr      z, pa_store
        cp      ':'
        jr      z, pa_store
        or      a
        jr      z, pa_store

        sub     '0'
        jr      c, pa_error
        cp      10
        jr      nc, pa_error

        ; value = value * 10 + digit
        ld      b, a
        ld      a, c
        add     a, a                    ; *2
        add     a, a                    ; *4
        add     a, c                    ; *5
        add     a, a                    ; *10
        add     a, b
        ld      c, a
        inc     hl
        jr      pa_digit

pa_store:
        ld      a, c
        ld      (de), a
        inc     de
        pop     bc
        dec     b
        jr      z, pa_port

        inc     hl                      ; Skip separator
        jr      pa_octet

pa_port:
        ; The fourth octet terminator must be ':'.
        ld      a, (hl)
        cp      ':'
        jr      nz, pa_port_error
        inc     hl
        ld      de, 0                   ; Port value

pa_port_loop:
        ld      a, (hl)
        or      a
        jr      z, pa_port_done

        sub     '0'
        jr      c, pa_port_error
        cp      10
        jr      nc, pa_port_error

        ; port = port * 10 + digit
        push    af
        ld      a, e
        ld      c, a
        ld      a, d
        ld      b, a

        ; DE = DE * 10
        sla     e
        rl      d                       ; *2
        sla     e
        rl      d                       ; *4
        ld      a, e
        add     a, c
        ld      e, a
        ld      a, d
        adc     a, b
        ld      d, a                    ; *5
        sla     e
        rl      d                       ; *10

        pop     af
        add     a, e
        ld      e, a
        ld      a, d
        adc     a, 0
        ld      d, a

        inc     hl
        jr      pa_port_loop

pa_port_done:
        ld      (dest_port), de
        xor     a
        ret

pa_port_error:
        ld      a, 1
        ret

pa_error:
        pop     bc
        ld      a, 1
        ret

; -----------------------------------------------------------------------------
; Send 64 bytes from SERIAL_TX_BUF
; Returns: A = 0 on success, 1 on error
; -----------------------------------------------------------------------------
net_send:
        ld      a, (tcp_conn)
        ld      b, a
        ld      a, TCP_SEND
        ld      de, SERIAL_TX_BUF
        ld      hl, 64                  ; Length
        ld      c, 1                    ; Push flag
        call    unapi_call
        ret

; -----------------------------------------------------------------------------
; Receive 64 bytes into SERIAL_RX_BUF
; Returns: A = 0 on success, 1 on error
; -----------------------------------------------------------------------------
net_recv:
        ; Wait for data available
nr_wait:
        call    net_available
        cp      64
        jr      nc, nr_ready

        ; Brief delay
        ld      b, 50
nr_delay:
        djnz    nr_delay
        jr      nr_wait

nr_ready:
        ld      a, (tcp_conn)
        ld      b, a
        ld      a, TCP_RCV
        ld      de, SERIAL_RX_BUF
        ld      hl, 64                  ; Max length
        call    unapi_call
        ret

; -----------------------------------------------------------------------------
; Close connection
; -----------------------------------------------------------------------------
net_close:
        ld      a, (tcp_conn)
        ld      b, a
        ld      a, TCP_CLOSE
        call    unapi_call
        ret

; -----------------------------------------------------------------------------
; Check bytes available
; Returns: A = bytes available (capped at 255)
; -----------------------------------------------------------------------------
net_available:
        ld      a, (tcp_conn)
        ld      b, a
        ld      hl, 0                   ; Connection details not required
        ld      a, TCP_STATE
        call    unapi_call
        or      a
        ret     nz

        ; TCP_STATE returns available incoming bytes in HL.
        ld      a, h
        or      a
        jr      nz, na_many             ; High byte set = lots
        ld      a, l
        ret

na_many:
        ld      a, 255
        ret

; -----------------------------------------------------------------------------
; UNAPI Call Helper
; Input: A = function number
;        Other registers as needed by function
; Output: As defined by function
; -----------------------------------------------------------------------------
unapi_call:
        ld      ix, (unapi_entry)
        push    af
        ld      a, ixh
        cp      $C0
        jr      nc, uc_direct
        ld      a, (unapi_slot)
        ld      iyh, a
        ld      iyl, 0
        pop     af
        call    CALSLT
        ret

uc_direct:
        pop     af
        jp      (ix)
