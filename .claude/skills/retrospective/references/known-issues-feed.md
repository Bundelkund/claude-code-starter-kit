# Known Issues Feed

Phase 8 of the retrospective: Surface recurring/systemic problems to known-issues.md.

---

## Process

1. Collect all findings with P0/P1 from Phase 6
2. Filter: only recurring or systemic problems (not one-time incidents)
3. Read `.claude/known-issues.md`, check H2 titles for duplicates
4. If exists: update `Last seen` date + increment `Occurrences`
5. If new: propose a new KI-NNN entry (increment from last ID)

## User Interaction

Present to user:
> "I found N systemic issues. Add to known-issues.md?"
> - KI-NNN: [Title] (P0) -- NEW
> - KI-002: [Title] -- UPDATE (occurrences 3 -> 4)

**Only write on explicit user confirmation.**

## Entry Format

```markdown
## KI-NNN: [Problem Title]
- **Severity**: P0/P1/P2
- **Source**: retrospective
- **First seen**: YYYY-MM-DD
- **Last seen**: YYYY-MM-DD
- **Occurrences**: N
- **Status**: open / mitigated / resolved
- **Resolution**: null or description
```
