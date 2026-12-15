# QA Setup Changes

Records what the QA gate baked into this template does, and why the numbers are what they are.

## Coverage thresholds are a floor

These coverage numbers are the minimum for the scaffold. In your real project, raise them as you add tested features following the template's patterns — never lower them.

| Package | Lines | Functions | Branches | Statements |
|---|---|---|---|---|
| `apps/web` | 60 | 60 | 50 | 60 |
| `packages/contracts` | 90 | 90 | 85 | 90 |
| `apps/backend` | 25 | 20 | 20 | 25 |
| `packages/auth` | 80 | 80 | 30 | 80 |
| `packages/db` | no tests yet — `test:cov` is a no-op |

## Excluded example/demo code

None. The template's demo modules (todos, tickets, examples) and their coverage exclusions have been removed.
