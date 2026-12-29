Records F010 as `COMPLETE` and applies F012's simplicity pass.

- F010: `COMPLETE` with `Proof: F010 PASS`. Its macOS result on `main` comes from PR #16, which contains it.
- F012: still `IN REVIEW` (`/code-review` outstanding). Small cuts in `verify.sh` and its test; no behavior change intended.

Tested: full `verify.sh` on macOS. Linux is left to CI.
