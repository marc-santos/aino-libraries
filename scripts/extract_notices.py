import sys, re
pat = re.compile(r'Permission is hereby granted|Redistribution and use in source|Permission to use, copy, modify|in the public domain|placed in the public domain|Apache License')
def block(path):
    text = open(path, encoding='utf-8', errors='replace').read()
    # every /* ... */ comment that holds license text
    out = []
    for m in re.finditer(r'/\*.*?\*/', text, re.S):
        c = m.group(0)
        if pat.search(c):
            lines = c.split('\n')
            clean = []
            for l in lines:
                l = re.sub(r'^\s*/\*+\s?', '', l)
                l = re.sub(r'\s*\*+/\s*$', '', l)
                l = re.sub(r'^\s*\*\s?', '', l)
                clean.append(l.rstrip())
            while clean and not clean[0].strip(): clean.pop(0)
            while clean and not clean[-1].strip(): clean.pop()
            out.append('\n'.join(clean))
    if not out:
        # // comments
        lines = [re.sub(r'^\s*//\s?', '', l) for l in text.split('\n')[:80] if l.strip().startswith('//')]
        if any(pat.search(l) for l in lines): out.append('\n'.join(lines))
    return out
for path in sys.argv[2:]:
    blocks = block(path)
    if not blocks:
        print(f"MISSING {path}", file=sys.stderr); continue
    print("-" * 78)
    print(f"{sys.argv[1]}{path}")
    print()
    print('\n\n'.join(blocks))
    print()
