"""Assemble the skill and its local topic references in index order."""
import re
from pathlib import Path


def load_guide(entry: Path) -> str:
    """Keep standalone guides working and follow only direct Markdown files in references."""
    index = entry.read_text(encoding="utf-8")
    topics = re.findall(r"^- \[[^\]]+\]\((references/[a-z0-9-]+\.md)\)$", index, re.M)
    if not topics:
        return index
    parts = [index.rstrip()]
    for topic in topics:
        path = entry.parent / topic
        if path.resolve().parent != entry.parent.resolve() / "references":
            raise ValueError(f"Outside the guide directory: {topic}")
        parts.append(path.read_text(encoding="utf-8").rstrip())
    return "\n\n".join(parts) + "\n"
