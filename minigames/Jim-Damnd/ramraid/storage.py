import hashlib, json, os, tempfile
from pathlib import Path


def folder():
    override = os.environ.get("RAMRAID_DATA")
    if override:
        return Path(override).expanduser()
    root = os.environ.get("XDG_DATA_HOME")
    if os.name == "nt":
        root = os.environ.get("LOCALAPPDATA")
    return (Path(root) if root else Path.home() / ".local" / "share") / "jim-damnds-ram"


def write_atomic(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = None
    try:
        with tempfile.NamedTemporaryFile("w", dir=path.parent, encoding="utf8", delete=False) as f:
            tmp = Path(f.name)
            json.dump(value, f, indent=2, ensure_ascii=False)
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp, path)
    finally:
        if tmp and tmp.exists():
            tmp.unlink()


def read_optional(path, default):
    try:
        with path.open(encoding="utf8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


def course_id(data):
    return hashlib.sha256(
        json.dumps(data, sort_keys=True, separators=(",", ":")).encode()
    ).hexdigest()[:16]
