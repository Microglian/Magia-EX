"""Tests the credit limits and safety rules of tools/art/pixai.py. Uses no network and no credits."""

import io
import pathlib
import sys
import tempfile
import unittest
import urllib.error

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2] / "tools" / "art"))
import pixai  # noqa: E402

FRONT = "form_1/battle_front"


class FakePicture:
    def __init__(self, data):
        self.data = data

    def save(self, path):
        pathlib.Path(path).write_bytes(self.data)


class PixaiTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = pathlib.Path(folder.name)
        self.record = pixai.Record("test_girl", self.root)
        self.sent = []

    def api(self, method, path, body=None):
        self.sent.append(body)
        return {"id": f"task{len(self.sent)}"}

    def make(self, **options):
        return pixai.generate(self.record, FRONT, "a girl", api=self.api, **options)

    def test_asks_for_one_picture_at_a_time(self):
        self.make()
        self.assertEqual(self.sent[0]["batchSize"], 1)

    def test_stops_after_ten_runs_even_after_a_restart(self):
        for _ in range(10):
            self.make()
        self.record = pixai.Record("test_girl", self.root)
        with self.assertRaisesRegex(pixai.PixaiError, "limit"):
            self.make()
        self.assertEqual(len(self.sent), 10)

    def test_lost_connection_counts_and_is_not_repeated(self):
        calls = []

        def broken(*_):
            calls.append(1)
            raise TimeoutError

        with self.assertRaises(TimeoutError):
            pixai.generate(self.record, FRONT, "a girl", api=broken)
        self.assertEqual(len(calls), 1)
        self.assertEqual(len(pixai.Record("test_girl", self.root).runs(FRONT)), 1)

    def test_refused_request_does_not_count(self):
        def refuse(*_):
            raise urllib.error.HTTPError("", 400, "", {}, io.BytesIO(b"bad size"))

        with self.assertRaisesRegex(pixai.PixaiError, "bad size"):
            pixai.generate(self.record, FRONT, "a girl", api=refuse)
        self.assertEqual(self.record.runs(FRONT), [])

    def test_prompt_is_recorded_for_the_user(self):
        self.make(seed=7)
        text = (self.root / "docs/art_prompts/test_girl.md").read_text("utf-8")
        self.assertIn("a girl", text)
        self.assertIn("**Seed:** 7", text)

    def test_reference_uses_the_finished_picture(self):
        self.make()["media_id"] = "media1"
        pixai.generate(self.record, "form_1/battle_back", "her back", references=[FRONT + ":1"], api=self.api)
        self.assertEqual(self.sent[-1]["contextImages"], ["media1"])

    def test_never_replaces_the_users_own_picture(self):
        self.make()
        target = pixai.choose(self.record, FRONT, 1, None, make=lambda _: FakePicture(b"ours"))
        pixai.choose(self.record, FRONT, 1, None, make=lambda _: FakePicture(b"ours again"))
        target.write_bytes(b"the user's picture")
        with self.assertRaisesRegex(pixai.PixaiError, "by hand"):
            pixai.choose(self.record, FRONT, 1, None, make=lambda _: FakePicture(b"ours"))
        self.assertEqual(target.read_bytes(), b"the user's picture")


if __name__ == "__main__":
    unittest.main()
