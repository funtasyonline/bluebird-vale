"""Exercise mail delivery and one-time codes entirely in memory."""
import unittest
from verify import Challenges


class Verification(unittest.TestCase):
    def test_codes(self):
        now, mailbox = [0], {}
        api = Challenges(mailbox.__setitem__, lambda: now[0])
        address = "traveler@example.com"
        self.assertEqual(api.submit("/send", {"email": "bad address"})[0], 400)
        status, data = api.submit("/send", {"email": address})
        self.assertEqual(status, 200)
        self.assertEqual(set(data), {"challenge"})
        self.assertEqual(api.submit("/send", {"email": address})[0], 429)
        check = dict(data, code=mailbox[address])
        self.assertEqual(api.submit("/check", check), (200, {"verified": True}))
        self.assertEqual(api.submit("/check", check)[0], 400)
        for expire in (True, False):
            now[0] += 61
            _, data = api.submit("/send", {"email": address})
            if expire:
                now[0] += 601
            else:
                for _ in range(5):
                    self.assertEqual(api.submit("/check", dict(data, code="bad"))[0], 400)
            self.assertEqual(api.submit("/check", dict(data, code=mailbox[address]))[0], 400)


if __name__ == "__main__":
    unittest.main()
