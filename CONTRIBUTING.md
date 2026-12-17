# Contributing

## Documentation as Contract

[`README.md`](README.md) and [`SPEC.md`](SPEC.md) are contracts: define new features and changes in them first, then implement to match their text. They cover different domains and shouldn't overlap; any contradiction or drift between them is a bug to fix, not something to take sides on.

- [`README.md`](README.md) — project overview and quickstart.
- [`SPEC.md`](SPEC.md) — data contract, architecture, and design decisions.

## Git Hooks

Enable the pre-commit hook (runs `ruff` format and lint checks):

```bash
git config core.hooksPath .githooks
```

## Testing

Add a focused unit test in `tests/` for any new parser, data transform, or non-trivial logic. Skip tests for trivial wrappers or CLI wiring.

## Docs Rule

Keep documentation short and about intent, contracts, and non-obvious decisions. Do not repeat facts already enforced by code, config, or tooling: CLI flags, environment variable lists, column lists, dependencies, workflow steps, lint rules, or test commands. Update `SPEC.md` only when behavior or a contract changes, not for internal refactors.
