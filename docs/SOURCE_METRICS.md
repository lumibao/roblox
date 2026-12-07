# Reproducible Luau source metrics

Run `python3 tools/source_metrics.py` from the repository root; add `--write-report` to regenerate this report. Only `src/**/*.lua` is counted. XML, generated assets, Python tools, ZIP contents and Git diffs are excluded.

| Metric | Result |
|---|---:|
| Luau source files | 50 |
| Raw lines | 12,760 |
| Nonblank lines | 11,728 |
| Code or mixed code/comment lines (lexical, not executable statements) | 11,198 |
| Comment-only lines | 530 |
| Blank lines | 1,032 |
| Source bytes | 602,750 |
| Reliably measured executable lines | Not measured |
| Embedded ModuleScripts | 46 |
| All embedded scripts | 50 |
| Modules with a static name reference | 46 of 46 |
| Broad implemented system groups (partial, inventoried below) | 20 |

The lexical classifier counts a line containing code and a trailing comment as code, not twice. Blank lines are whitespace-only, including inside multiline comments. It does not infer whether a line runs, nor whether an embedded module is reachable in Studio. The project uses authored generated registries for expedition and stargazing data; these are included in the source count, but are content definitions, not proof of gameplay completeness.

The 20 broad groups are: profile/persistence; story quests; side quests; inventory; discoveries; regional trails; stargazing; magic; fishing; gardening; cooking; photo composition; companion/bond; housing; travel; weather/events; cinematics; anniversary/proposal; UI/settings; and audio/animation. These are functional code categories, not 20 feature-complete or runtime-verified systems. Static name references do not prove a module loads or works in Studio; a trustworthy count of runtime-integrated modules is not available here.

For a qualitative inventory of systems and integration status, see `EXPANSION_AUDIT.md` and `DEBUG_AND_TEST_REPORT.md`; counting systems is a categorization, not a runtime measurement.
