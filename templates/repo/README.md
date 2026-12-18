# <Project name>

<One sentence on what this service does.>

This repo uses the [software factory](https://github.com/faixanpervaix/software-factory) paved road.

## How work flows

1. A PRD becomes a **Feature** issue (use the Feature template).
2. The spec, plan and tasks are approved (**Gate 1**), and each task becomes a **Task** issue.
3. Each task is delivered in one PR. CI and security checks must pass, and a code owner reviews and merges (**Gate 2**).
4. Merging to `main` deploys to `dev`, then `staging`, then waits for approval before `prod` (**Gate 3**).

## Local development

```bash
# install
# run
# test
```

## Pipeline

See [.github/workflows/pipeline.yml](.github/workflows/pipeline.yml). The reusable workflows it calls live in the factory repo.
