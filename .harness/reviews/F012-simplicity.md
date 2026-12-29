# F012 — simplicity pass (fresh context, on d25fd5a): 4

1. The per-row `ran` file -> replaced by a look for an `ok` line.
2. `red=0; ran=0` in the subshell -> cut.
3. "Ctrl-C doesn't stop them" in the template row -> kept: it is what someone sees when turning the option on.
4. Last `rm -f ../later` in the test -> cut.
