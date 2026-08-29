# Rachel MSX Client

Render-only client for the Rachel card game, connecting to an iOS host via GR8NET Ethernet adapter.

## Requirements

- MSX, MSX2, or MSX turbo R
- GR8NET cartridge (or compatible TCP/IP adapter)
- [Pasmo](https://pasmo.speccy.org/) Z80 assembler

## Building

```bash
# Install Pasmo (macOS)
brew install pasmo

# Build
make

# Output: build/rachel.com (MSX-DOS executable)
```

## Protocol Conformance

The client speaks RUBP v1 using platform ID `0x0008`. Its real Z80 codec is
tested against the canonical protocol vectors, including action encoders,
public-state decoding, and private hand updates:

```bash
make conformance
```

Set `RUBP_FIXTURES` or keep the canonical `rachel-multiverse/protocol`
repository beside this checkout. Set `EMU198X_MSX` when the headless emulator
is not in its default development location and `EMU198X_MSX_BIOS` to a 32 KiB
MSX1 BIOS; the CI uses freely redistributable C-BIOS.

## Hardware Setup

Install the GR8NET cartridge and ensure network connectivity. The client uses the GR8NET UNAPI for TCP/IP operations.

## Network Configuration

On startup, enter the host address in the format:
```
HOST:PORT> 192.168.1.100:6502
```

## Architecture

This is a **render-only client** - the iOS host runs the game engine and sends display state via the RUBP binary protocol. The MSX:

1. Connects to host via TCP/IP (GR8NET UNAPI)
2. Receives game state updates (64-byte RUBP messages)
3. Renders the game display (40-column text mode)
4. Sends player input back to host

## File Structure

```
src/
  main.asm       - Entry point, main loop
  display.asm    - BIOS text output routines
  input.asm      - Keyboard handling
  game.asm       - Game screen rendering
  connect.asm    - Connection UI
  rubp.asm       - RUBP protocol encoding/decoding
  net/
    gr8net.asm   - GR8NET UNAPI TCP driver
```

## Protocol

Uses RUBP (Rachel Unified Binary Protocol) - 64-byte fixed messages with 16-byte header and 48-byte payload. Full specification: [rachel-multiverse/protocol](https://github.com/rachel-multiverse/protocol).

## Related Projects

- [rachel-ios](https://github.com/rachel-multiverse/rachel-ios) - iOS host application
- [rachel-zx-spectrum](https://github.com/rachel-multiverse/rachel-zx-spectrum) - ZX Spectrum client
- [rachel-amstrad-cpc](https://github.com/rachel-multiverse/rachel-amstrad-cpc) - Amstrad CPC client
- [rachel-c64](https://github.com/rachel-multiverse/rachel-c64) - Commodore 64 client
- [rachel-atari8](https://github.com/rachel-multiverse/rachel-atari8) - Atari 8-bit client
- [rachel-apple2](https://github.com/rachel-multiverse/rachel-apple2) - Apple II client
