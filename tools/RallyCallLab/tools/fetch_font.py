"""Install the exact LXGW WenKai build used for the Lab baseline."""
import hashlib
from pathlib import Path
import shutil
import tempfile
import urllib.request

FONT = Path(__file__).resolve().parents[1] / "Fonts" / "WenKai.ttf"
URL = "https://github.com/lxgw/LxgwWenKai/releases/download/v1.530/LXGWWenKai-Regular.ttf"
SHA256 = "2d73eea94ad808999d90c0000c239a84a33b09d4bc6ab6c5b8bbf1eda8a7fc8b"


def verify(path):
    if hashlib.sha256(path.read_bytes()).hexdigest() != SHA256:
        raise SystemExit(f"Unexpected SHA-256 for {path}. Check the font before retrying.")


def main():
    if FONT.exists():
        verify(FONT)
    else:
        FONT.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(dir=FONT.parent, suffix=".tmp", delete=False) as out:
            temp = Path(out.name)
        try:
            with urllib.request.urlopen(URL, timeout=60) as response, temp.open("wb") as out:
                shutil.copyfileobj(response, out)
            verify(temp)
            temp.replace(FONT)
        finally:
            temp.unlink(missing_ok=True)
    print(f"Verified LXGW WenKai 1.530: {FONT}")


if __name__ == "__main__":
    main()
