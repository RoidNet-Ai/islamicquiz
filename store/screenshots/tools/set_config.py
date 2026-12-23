# -*- coding: utf-8 -*-
"""Copy lifted from store/make_feature_graphic.py so the gates can read it.

Extracted by AST from the repo's own compositor, not retyped. The frames are
drawn by store/make_feature_graphic.py. This file is the copy side only, so the gates run without a renderer.
"""

COPY = {'en': ('Learn the Quran, one question at a time', None),
 'ar': ('تعلّم القرآن سؤالًا بعد سؤال', None)}



def _flat(x):
    if isinstance(x, str):
        return [x]
    if isinstance(x, dict):
        out = []
        for y in x.values():
            out += _flat(y)
        return out
    if isinstance(x, (list, tuple)):
        out = []
        for y in x:
            out += _flat(y)
        return out
    return []


def as_frames():
    frames = []
    for name, val in list(globals().items()):
        if name.startswith("_") or not isinstance(val, (dict, list)) or not val:
            continue
        pairs = val.items() if isinstance(val, dict) else [("", val)]
        for lang, rows in pairs:
            if isinstance(rows, dict):
                texts = _flat(rows)
                if texts:
                    frames.append({"lang": str(lang), "pill": texts[0], "sub": " ".join(texts[1:]),
                                   "lines": [[(t, True)] for t in texts[1:]]})
                continue
            if not isinstance(rows, (list, tuple)):
                continue
            for row in rows:
                t = _flat(row)
                if not t:
                    continue
                frames.append({"lang": str(lang), "pill": t[0], "sub": " ".join(t[1:]),
                               "lines": [[(x, True)] for x in t[1:]]})
    return frames


def as_brand():
    return {"brand": {}}
