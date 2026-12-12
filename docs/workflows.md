Workflows
----------
This document explains our GitHub workflows and team strategies for managing them.

1) For making commits
    - Work happens on a branch, never directly on `main`.
    - Name branches after what they do, e.g. `documentation` or `workflow`.
    - Write commit messages that describe what changed and why, not just "fix" or "update".
    - Open a pull request into `main` when the branch is ready. At least one other team member must review and approve it before it can merge.
    - A PR can't merge unless it passes both CI checks (below): pytest and ruff. If either fails, fix it on the branch and push again. 

2) Continuous integration (CI)
   We have two GitHub Actions workflows that run automatically on every push and every pull request targeting `main`.
   **Tests (`runPythonTests.yml`)**
   Runs our pytest suite on every push and PR, so a broken test can't merge into `main` unnoticed. It also spins up a real, throwaway Postgres database container for the duration of the run. 
   **Lint (`RunRuff`)**
   Runs Ruff against the codebase on every push and PR, checking both for lint issues (unused imports, style problems, etc.) and that code is formatted consistently.
