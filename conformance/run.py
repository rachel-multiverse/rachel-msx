#!/usr/bin/env python3
"""Exercise the MSX client's real Z80 RUBP codec against canonical vectors."""

import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
BUILD = os.path.join(HERE, "build")
FIXTURES = os.environ.get(
    "RUBP_FIXTURES",
    os.path.abspath(os.path.join(HERE, "..", "..", "protocol", "specs", "fixtures", "rubp-messages-v1.json")),
)
EMU = os.environ.get(
    "EMU198X_MSX",
    os.path.expanduser("~/Projects/198x/Emu198x/emu198x/target/debug/emu198x-msx"),
)
MSX_BIOS = os.environ.get("EMU198X_MSX_BIOS")
ROM = os.path.join(BUILD, "harness.rom")
SCRIPT = os.path.join(BUILD, "session.json")

ENC = {"hello": 0xC000, "play_card": 0xC040, "draw_card": 0xC080}
WELC, GS, START, DRAWN, DONE = 0xC100, 0xC110, 0xC130, 0xC160, 0xC0FF


def golden(fixtures, name):
    return bytes.fromhex(next(m["hex"] for m in fixtures["messages"] if m["name"] == name))


def emit(label, data):
    rows = [f"{label}:"]
    for offset in range(0, len(data), 16):
        rows.append("        defb " + ",".join(f"${b:02x}" for b in data[offset:offset + 16]))
    return "\n".join(rows)


def prepare(fixtures):
    os.makedirs(BUILD, exist_ok=True)
    with open(os.path.join(BUILD, "vectors.inc"), "w") as output:
        output.write(emit("welcome_msg", golden(fixtures, "welcome")) + "\n")
        output.write(emit("game_state_msg", golden(fixtures, "game_state")) + "\n")
    subprocess.run(["pasmo", "harness.asm", ROM], cwd=HERE, check=True)


def capture():
    if not os.path.exists(EMU):
        sys.exit(f"emu198x-msx not found at {EMU}")
    if not MSX_BIOS or not os.path.exists(MSX_BIOS):
        sys.exit("set EMU198X_MSX_BIOS to a 32 KiB MSX1 BIOS (C-BIOS is supported)")
    reads = [(DONE, 1)] + [(addr, 64) for addr in ENC.values()]
    reads += [(WELC, 7), (GS, 26), (START, 6), (DRAWN, 8)]
    steps = [{"action": "run_frames", "frames": 600}]
    steps += [{"action": "memory_read", "addr": addr, "len": length} for addr, length in reads]
    with open(SCRIPT, "w") as output:
        json.dump(steps, output)
    command = [EMU, "--headless", "--bios", MSX_BIOS, "--cart", ROM, "--script", SCRIPT]
    result = subprocess.run(
        command,
        cwd=HERE, capture_output=True, text=True,
    )
    if result.returncode:
        detail = result.stderr.strip() or result.stdout.strip() or "no emulator output"
        sys.exit(f"emu198x-msx failed: {detail}")
    return {item["addr"]: bytes(item["bytes"]) for item in json.loads(result.stdout)["observations"]
            if item.get("kind") == "memory_read"}


def u16be(data, offset):
    return (data[offset] << 8) | data[offset + 1]


def main():
    if not os.path.exists(FIXTURES):
        sys.exit(f"canonical RUBP fixtures not found at {FIXTURES}; set RUBP_FIXTURES")
    with open(FIXTURES) as source:
        fixtures = json.load(source)
    prepare(fixtures)
    if "--assemble-only" in sys.argv[1:]:
        print("RESULT: MSX conformance harness assembled successfully.")
        return
    reads = capture()
    if reads.get(DONE, b"\0") != b"\xaa":
        sys.exit("conformance harness did not finish")

    failures = []
    known_hello = set(range(16, 32)) | {33} | set(range(36, 44))
    for name, addr in ENC.items():
        got, want = reads[addr], golden(fixtures, name)
        differences = [index for index in range(64) if got[index] != want[index]]
        unexpected = [index for index in differences if name != "hello" or index not in known_hello]
        if unexpected:
            failures.append(f"{name}: unexpected byte differences {unexpected}")
        else:
            print(f"{name}: PASS" + (" (documented identity/reconnect differences)" if differences else ""))

    welcome = golden(fixtures, "welcome")[16:]
    got = reads[WELC]
    welcome_checks = [
        ("playerID", u16be(got, 0), u16be(welcome, 0)),
        ("gameID", u16be(got, 2), u16be(welcome, 2)),
        ("playerCount", got[4], welcome[4]),
        ("myIndex", got[5], welcome[1]),
        ("connState", got[6], 2),
    ]

    state = golden(fixtures, "game_state")[16:]
    got_state = reads[GS]
    state_checks = [("state prefix", got_state[:17], state[:17])]
    state_checks += [("state hash", got_state[17:25], state[24:32]), ("hash valid", got_state[25], 1)]
    hand_checks = [
        ("game start", reads[START], bytes([5, 2, 3, 4, 5, 6])),
        ("card drawn", reads[DRAWN], bytes([7, 2, 3, 4, 5, 6, 7, 8])),
    ]
    for label, got_value, want_value in welcome_checks + state_checks + hand_checks:
        if got_value != want_value:
            failures.append(f"{label}: got {got_value!r}, want {want_value!r}")
        else:
            print(f"{label}: PASS")

    if failures:
        print("\n".join(f"FAIL: {failure}" for failure in failures), file=sys.stderr)
        sys.exit(1)
    print("RESULT: MSX encoders, decoders, and hand updates conform to RUBP v1.")


if __name__ == "__main__":
    main()
