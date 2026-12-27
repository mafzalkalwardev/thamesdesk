import pathlib, unittest

ROOT = pathlib.Path(__file__).resolve().parent
LIVE_IP = ".".join(("89", "168", "127", "135"))
SKIP_SUFFIXES = {".png", ".gif", ".jpg", ".jpeg", ".webp", ".ico"}


class PublicRepo(unittest.TestCase):
    def test_live_server_details_are_absent(self):
        leaked = []
        for path in ROOT.rglob("*"):
            if not path.is_file() or path.suffix.lower() in SKIP_SUFFIXES:
                continue
            if ".git" in path.parts:
                continue
            text = path.read_text(encoding="utf-8", errors="ignore")
            if LIVE_IP in text or f"thamesdesk.{LIVE_IP}.nip.io" in text:
                leaked.append(str(path.relative_to(ROOT)))
        self.assertEqual(leaked, [])
