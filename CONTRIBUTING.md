# Contributing

1. Run `scripts/validate-project.sh --strict` before opening a pull request. CI runs the same.
2. **No unverified claims.** Do not write that something works, is faster or uses less memory unless a test or a saved
   benchmark report proves it. Say "not tested" instead.
3. Python: standard library only in `axiom-core`; GTK code stays in the app packages. Every identifier that reaches a
   subprocess must pass through `axiom_core.validation`. No `shell=True`.
4. Anything needing root must be a new action in `system/security/axiom-helper` **and** `axiom_core/privileged.py`
   (a test enforces that both lists match), with validation and a test.
5. Shell: `bash`, `set -euo pipefail`, shellcheck-clean.
6. Hardware reports are welcome: use the *Hardware report* issue template and say whether it was real hardware or a VM.
7. Package additions go in `editions/*/packages/*.txt`; Lite must stay light (a test blocks known heavy packages).
