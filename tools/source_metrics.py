#!/usr/bin/env python3
"""Reproducible Luau source line metrics; generated place XML is excluded.

Lines with both code and a comment count as code. Blank means whitespace only.
This lexical counter handles Luau short/long strings and long comments, but does
not attempt to infer how many lines are executable statements.
"""
from pathlib import Path
import json
import re
import sys
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
LONG = re.compile(r'\[(=*)\[')

def classify(text):
    result = {'raw': 0, 'blank': 0, 'comment_only': 0, 'code_or_mixed': 0}
    mode, end = 'normal', ''
    for line in text.splitlines():
        result['raw'] += 1
        if not line.strip():
            result['blank'] += 1
            continue
        i, code, comment = 0, False, False
        while i < len(line):
            if mode in ('long_comment', 'long_string'):
                if mode == 'long_comment': comment = True
                else: code = True
                j = line.find(end, i)
                if j == -1: break
                i, mode = j + len(end), 'normal'
                continue
            c = line[i]
            if c.isspace(): i += 1; continue
            if line.startswith('--', i):
                comment = True
                match = LONG.match(line, i + 2)
                if not match: break
                mode, end = 'long_comment', ']' + match.group(1) + ']'
                i = match.end()
                continue
            match = LONG.match(line, i)
            if match:
                code = True
                mode, end = 'long_string', ']' + match.group(1) + ']'
                i = match.end()
                continue
            if c in ('"', "'"):
                code = True
                quote = c
                i += 1
                while i < len(line):
                    if line[i] == '\\': i += 2
                    elif line[i] == quote: i += 1; break
                    else: i += 1
                continue
            code = True
            i += 1
        if code: result['code_or_mixed'] += 1
        elif comment: result['comment_only'] += 1
        else: raise ValueError('Unclassified nonblank line: ' + line)
    return result

def collect():
    files = sorted((ROOT / 'src').rglob('*.lua'))
    totals = {'raw': 0, 'blank': 0, 'comment_only': 0, 'code_or_mixed': 0}
    for file in files:
        counts = classify(file.read_text(encoding='utf-8'))
        for key in totals: totals[key] += counts[key]
    totals['files'] = len(files)
    totals['bytes'] = sum(file.stat().st_size for file in files)
    totals['nonblank'] = totals['raw'] - totals['blank']
    assert totals['raw'] == totals['blank'] + totals['comment_only'] + totals['code_or_mixed']
    return totals

def main():
    counts = collect()
    print(json.dumps(counts, indent=2))
    if '--write-report' not in sys.argv: return
    place = ROOT / 'Asteria_Final.rbxlx'
    counts_by_class = {}
    for node in ET.parse(place).iter('Item'):
        cls = node.attrib['class']
        counts_by_class[cls] = counts_by_class.get(cls, 0) + 1
    modules = counts_by_class.get('ModuleScript', 0)
    embedded = sum(counts_by_class.get(c, 0) for c in ('ModuleScript', 'LocalScript', 'Script'))
    files = list((ROOT / 'src').rglob('*.lua'))
    source_text = '\n'.join(p.read_text(encoding='utf8') for p in files)
    module_files = [p for p in files if not p.name.endswith(('.server.lua', '.client.lua'))]
    referenced = sum(1 for p in module_files if f'WaitForChild("{p.stem}")' in source_text or f'FindFirstChild("{p.stem}")' in source_text)
    report = f'''# Reproducible Luau source metrics

Run `python3 tools/source_metrics.py` from the repository root; add `--write-report` to regenerate this report. Only `src/**/*.lua` is counted. XML, generated assets, Python tools, ZIP contents and Git diffs are excluded.

| Metric | Result |
|---|---:|
| Luau source files | {counts['files']:,} |
| Raw lines | {counts['raw']:,} |
| Nonblank lines | {counts['nonblank']:,} |
| Code or mixed code/comment lines (lexical, not executable statements) | {counts['code_or_mixed']:,} |
| Comment-only lines | {counts['comment_only']:,} |
| Blank lines | {counts['blank']:,} |
| Source bytes | {counts['bytes']:,} |
| Reliably measured executable lines | Not measured |
| Embedded ModuleScripts | {modules:,} |
| All embedded scripts | {embedded:,} |
| Modules with a static name reference | {referenced:,} of {len(module_files):,} |
| Broad implemented system groups (partial, inventoried below) | 20 |

The lexical classifier counts a line containing code and a trailing comment as code, not twice. Blank lines are whitespace-only, including inside multiline comments. It does not infer whether a line runs, nor whether an embedded module is reachable in Studio. The project uses authored generated registries for expedition and stargazing data; these are included in the source count, but are content definitions, not proof of gameplay completeness.

The 20 broad groups are: profile/persistence; story quests; side quests; inventory; discoveries; regional trails; stargazing; magic; fishing; gardening; cooking; photo composition; companion/bond; housing; travel; weather/events; cinematics; anniversary/proposal; UI/settings; and audio/animation. These are functional code categories, not 20 feature-complete or runtime-verified systems. Static name references do not prove a module loads or works in Studio; a trustworthy count of runtime-integrated modules is not available here.

For a qualitative inventory of systems and integration status, see `EXPANSION_AUDIT.md` and `DEBUG_AND_TEST_REPORT.md`; counting systems is a categorization, not a runtime measurement.
'''
    (ROOT / 'docs/SOURCE_METRICS.md').write_text(report, encoding='utf8')

if __name__ == '__main__': main()
