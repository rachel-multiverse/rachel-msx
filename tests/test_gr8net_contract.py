import re
import unittest
from pathlib import Path


SOURCE = (Path(__file__).parents[1] / "src/net/gr8net.asm").read_text()


class GR8NetContractTests(unittest.TestCase):
    def test_tcp_ip_unapi_function_numbers(self):
        expected = {
            "TCP_OPEN": 13,
            "TCP_CLOSE": 14,
            "TCP_ABORT": 15,
            "TCP_STATE": 16,
            "TCP_SEND": 17,
            "TCP_RCV": 18,
        }
        for name, number in expected.items():
            self.assertRegex(SOURCE, rf"(?m)^{name}\s+equ\s+{number}$")

    def test_discovery_uses_arg_and_extbio_signature(self):
        self.assertIn("UNAPI_ARG       equ     $F847", SOURCE)
        self.assertIn("ld      de, $2222", SOURCE)
        self.assertRegex(SOURCE, r'ld\s+bc, 7\s+; "TCP/IP", NUL\s+ldir')

    def test_open_uses_parameter_block(self):
        block = SOURCE.split("tcp_open_params:", 1)[1].split("; ---", 1)[0]
        self.assertIn("defs    4, 0", block)
        self.assertIn("defw    $FFFF", block)
        self.assertRegex(
            SOURCE,
            r"ld\s+a, TCP_OPEN\s+ld\s+hl, tcp_open_params\s+call\s+unapi_call",
        )

    def test_send_and_receive_register_order(self):
        self.assertRegex(
            SOURCE,
            r"ld\s+a, TCP_SEND\s+ld\s+de, SERIAL_TX_BUF\s+ld\s+hl, 64",
        )
        self.assertRegex(
            SOURCE,
            r"ld\s+a, TCP_RCV\s+ld\s+de, SERIAL_RX_BUF\s+ld\s+hl, 64",
        )

    def test_state_uses_b_and_available_count_uses_hl(self):
        self.assertIn("ld      a, b                    ; B is the connection state", SOURCE)
        self.assertIn("; TCP_STATE returns available incoming bytes in HL.", SOURCE)
        self.assertNotIn("TCP_STATUS", SOURCE)


if __name__ == "__main__":
    unittest.main()
