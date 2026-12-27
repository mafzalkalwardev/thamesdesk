import pathlib, re, unittest

ROOT = pathlib.Path(__file__).resolve().parent
SKIP_SUFFIXES = {".png", ".gif", ".jpg", ".jpeg", ".webp", ".ico"}
PATTERNS = (
    re.compile(r"thamesdesk\.\d{1,3}(?:\.\d{1,3}){3}\.nip\.io"),
    re.compile(r"ubuntu@\d{1,3}(?:\.\d{1,3}){3}"),
)


class PublicRepo(unittest.TestCase):
    def test_live_server_details_are_absent(self):
        leaked = []
        for path in ROOT.rglob("*"):
            if not path.is_file() or path.suffix.lower() in SKIP_SUFFIXES:
                continue
            if ".git" in path.parts:
                continue
            text = path.read_text(encoding="utf-8", errors="ignore")
            if any(pattern.search(text) for pattern in PATTERNS):
                leaked.append(str(path.relative_to(ROOT)))
        self.assertEqual(leaked, [])
