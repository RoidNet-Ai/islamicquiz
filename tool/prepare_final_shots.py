#!/usr/bin/env python3
"""Map raw captures to semantic final shots by language + scene.

Reads store/factory.json. Sources:
  emulator:<file>    -> build/emulator-shots/<file>   (Android emulator)
  store_shots:<file> -> build/store_shots/<file>      (Flutter test engine)
Output: build/final-shots/<lang>-<scene>.png + provenance.json.

Fails loudly (exit 1, every missing scene named) instead of producing a
partial set silently. UI dumps are read locally for marker verification
only; they are never copied into the output.
"""
import argparse
import hashlib
import json
import shutil
import sys
from datetime import datetime, timezone
from pathlib import Path

PNG_MAGIC = b"\x89PNG\r\n\x1a\n"
MIN_PNG_BYTES = 4096


def load_factory(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def resolve(spec, roots):
    kind, _, rel = spec.partition(":")
    if kind not in roots:
        raise ValueError(f"unknown capture root in {spec!r}")
    return roots[kind] / rel


def check_png(path):
    data = path.read_bytes()
    if not data.startswith(PNG_MAGIC):
        return f"{path} is not a PNG"
    if len(data) < MIN_PNG_BYTES:
        return f"{path} is only {len(data)} bytes (blank or truncated capture?)"
    return None


def check_dump(dump_path, markers):
    """Visible-text check from a local UI dump. Returns error or None."""
    if not dump_path.is_file():
        return f"declared UI dump missing: {dump_path}"
    text = dump_path.read_text(encoding="utf-8", errors="replace")
    if not any(m in text for m in markers):
        return (f"none of the expected markers {markers!r} visible in "
                f"{dump_path} (wrong language or wrong screen?)")
    return None


def prepare(factory, roots, out_dir):
    """Returns (records, errors). Copies every scene it can; caller decides
    the exit code. Provenance is written either way so a failed run still
    says exactly what was found and what was missing."""
    out_dir.mkdir(parents=True, exist_ok=True)
    records, errors = [], []
    for lang in factory["app"]["languages"]:
        for scene in factory["scenes"]:
            chosen, reasons = None, []
            for cand in scene["candidates"][lang]:
                src = resolve(cand["path"], roots)
                if not src.is_file():
                    reasons.append(f"{cand['path']}: not found")
                    continue
                err = check_png(src)
                if err:
                    reasons.append(err)
                    continue
                if cand.get("dump"):
                    err = check_dump(resolve(cand["dump"], roots),
                                     scene["markers"][lang])
                    if err:
                        reasons.append(err)
                        continue
                chosen = (cand, src)
                break
            if chosen is None:
                errors.append(f"{lang}/{scene['id']}: no usable capture "
                              f"({'; '.join(reasons)})")
                continue
            cand, src = chosen
            dest = out_dir / f"{lang}-{scene['id']}.png"
            shutil.copyfile(src, dest)
            records.append({
                "scene": scene["id"],
                "language": lang,
                "source": cand["source"],
                "original_path": str(src),
                "final_path": str(dest),
                "sha256": hashlib.sha256(dest.read_bytes()).hexdigest(),
                "ui_dump_checked": bool(cand.get("dump")),
                "time_utc": datetime.now(timezone.utc).isoformat(),
            })
    provenance = {
        "package": factory["app"]["package"],
        "version": factory["app"]["version"],
        "generated_utc": datetime.now(timezone.utc).isoformat(),
        "records": records,
        "missing": errors,
    }
    (out_dir / "provenance.json").write_text(
        json.dumps(provenance, ensure_ascii=False, indent=2), encoding="utf-8")
    return records, errors


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--factory", default="store/factory.json")
    ap.add_argument("--emulator-dir", default="build/emulator-shots")
    ap.add_argument("--store-shots-dir", default="build/store_shots")
    ap.add_argument("--out", default="build/final-shots")
    args = ap.parse_args(argv)
    factory = load_factory(args.factory)
    roots = {"emulator": Path(args.emulator_dir),
             "store_shots": Path(args.store_shots_dir)}
    records, errors = prepare(factory, roots, Path(args.out))
    for r in records:
        print(f"ok {r['language']}/{r['scene']} <- {r['original_path']} "
              f"({r['source']})")
    if errors:
        print(f"\nFAILED: {len(errors)} scene(s) missing or invalid:",
              file=sys.stderr)
        for e in errors:
            print(f"  - {e}", file=sys.stderr)
        print("Refusing to present a partial set as complete. Capture the "
              "missing scenes (see store/FACTORY.md) and rerun.",
              file=sys.stderr)
        return 1
    print(f"done: {len(records)} final shots in {args.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
