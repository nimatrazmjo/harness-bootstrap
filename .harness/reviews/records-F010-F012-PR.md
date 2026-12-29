Records F010 as `COMPLETE` and applies F012's simplicity pass.

- F010: `COMPLETE` with `Proof: F010 PASS`. Its macOS result on `main` comes from PR #16, which contains it.
- F012: still `IN REVIEW` until this is merged. Simplicity cuts, plus the five `/code-review` findings: dropping an acceptance item now needs the user's yes; only a cell starting with `yes` turns parallel mode on; clearer warnings and upgrade note.

Tested: full `verify.sh` on macOS. Linux is left to CI.
