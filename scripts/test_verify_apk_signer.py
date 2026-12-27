import unittest
from verify_apk_signer import verify

class VerifySignerTest(unittest.TestCase):
    expected = "4414dcea4a2485db2d616ba0b687a39ddeb05bbd51b720a6969eafd45dd2a539"

    def test_current_build_tools(self):
        report = ("Verifies\nVerified using v3 scheme (APK Signature Scheme v3): true\n"
                  "Number of signers: 1\nV3.0 Signer: certificate DN: CN=Offline Arcade Release\n"
                  f"V3.0 Signer: certificate SHA-256 digest: {self.expected}\n"
                  f"V3.0 Signer: public key SHA-256 digest: {'b'*64}\n")
        self.assertEqual(verify(report, self.expected), self.expected)

    def test_legacy_build_tools(self):
        report = f"Number of signers: 1\nSigner #1 certificate SHA-256 digest: {self.expected}\n"
        self.assertEqual(verify(report, self.expected), self.expected)

    def test_duplicate_scheme_same_signer(self):
        report = (f"Number of signers: 1\nV2 Signer: certificate SHA-256 digest: {self.expected}\n"
                  f"V3.0 Signer: certificate SHA-256 digest: {self.expected}\n")
        self.assertEqual(verify(report, self.expected), self.expected)

    def test_reject_mismatch(self):
        with self.assertRaises(ValueError):
            verify(f"Number of signers: 1\nV3.0 Signer: certificate SHA-256 digest: {'b'*64}\n", self.expected)

    def test_reject_multiple_signers(self):
        with self.assertRaises(ValueError):
            verify(f"Number of signers: 2\nV3.0 Signer: certificate SHA-256 digest: {self.expected}\n", self.expected)

    def test_reject_missing_digest(self):
        with self.assertRaises(ValueError):
            verify("Number of signers: 1\n", self.expected)

if __name__ == "__main__":
    unittest.main()
