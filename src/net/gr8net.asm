; =============================================================================
; GR8NET UNAPI NETWORK DRIVER - MSX
; =============================================================================

; -----------------------------------------------------------------------------
; UNAPI Constants
; -----------------------------------------------------------------------------
EXTBIO          equ     $FFCA           ; Extended BIOS call

; UNAPI Functions
UNAPI_GET_INFO  equ     0
TCPIP_GET_CAPAB equ     1
TCP_OPEN        equ     8
TCP_CLOSE       equ     9
TCP_ABORT       equ     10
TCP_STATE       equ     11
TCP_SEND        equ     12
TCP_RCV         equ     13
TCP_STATUS      equ     14

; TCP States
TCP_ST_CLOSED   equ     0
TCP_ST_ESTABLISHED equ  4

; -----------------------------------------------------------------------------
; UNAPI Variables
; -----------------------------------------------------------------------------
unapi_slot:     defb    0               ; Slot with UNAPI implementation
unapi_seg:      defb    0               ; Segment (for MegaRAM)
tcp_conn:       defb    0               ; TCP connection number

; Destination IP and port (parsed from input)
dest_ip:        defs    4, 0
dest_port:      defw    0

; -----------------------------------------------------------------------------
; Initialize network
; Returns: A = 0 on success, 1 on error
; -----------------------------------------------------------------------------
net_init:
        ; Find UNAPI implementation (TCP/IP)
        ld      de, unapi_id
        ld      hl, 0                   ; First implementation
        ld      a, 0                    ; UNAPI_GET_INFO
        call    unapi_call
        or      a
        jr      nz, ni_error

        ; Store slot info
        ld      a, b
        ld      (unapi_slot), a
        ld      a, c
        ld      (unapi_seg), a

        xor     a
        ret

ni_error:
        ld      a, 1
        ret

unapi_id:
        defb    "TCP/IP", 0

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

        ; Open TCP connection
        ld      a, TCP_OPEN
        ld      hl, dest_ip
        ld      de, (dest_port)
        ld      b, 0                    ; Passive = 0 (active connection)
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
        pop     af
        call    unapi_call

        cp      TCP_ST_ESTABLISHED
        jr      z, nc_success
        cp      TCP_ST_CLOSED
        jr      z, nc_error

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
        ; HL should now point past ':'
        ld      de, 0                   ; Port value

pa_port_loop:
        ld      a, (hl)
        or      a
        jr      z, pa_port_done

        sub     '0'
        jr      c, pa_error
        cp      10
        jr      nc, pa_error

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
        add     hl, bc                  ; Can't use HL here, use manual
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
        ld      hl, SERIAL_TX_BUF
        ld      de, 64                  ; Length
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
        ld      hl, SERIAL_RX_BUF
        ld      de, 64                  ; Max length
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
        ld      a, TCP_STATUS
        call    unapi_call

        ; BC = bytes available
        ld      a, b
        or      a
        jr      nz, na_many             ; High byte set = lots
        ld      a, c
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
        push    ix
        ld      ix, (unapi_slot - 1)    ; IXH = slot, IXL = segment
        call    EXTBIO
        pop     ix
        ret
