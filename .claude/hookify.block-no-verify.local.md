---
name: block-no-verify
enabled: true
event: bash
pattern: git\s.*(--no-verify|-c\s*core\.hooksPath)|git\s+commit(\s+--?[a-zA-Z-]+)*\s+-[a-zA-Z]*n[a-zA-Z]*\b
action: block
---

# Commit hook bypass blocked

`githooks/pre-commit` = gitleaks + `make lint` + `make test`; skipping can leak a credential into history. Fix failing check, or ask user to run commit themselves if bypass intended.
