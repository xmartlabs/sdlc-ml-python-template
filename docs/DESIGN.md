# Design

> **Status: TEMPLATE** — not filled in; agents skip it. Optional: delete this line once
> the content is real, delete sections that do not apply, or delete the file.

Read this before changing how people or programs interact with the product: UI, API,
CLI, pipeline inputs and outputs, or the architecture behind an interface. Layering
and module placement stay in `.github/architecture.md`.

## Principles

- <Principle, and what it rules out.> _Example: "One way to do each task; a new flag
  needs a use case the existing ones cannot cover."_

## Simplicity and maintainability

- <The complexity this project accepts, and what it refuses to add>

## Consistency

- <Shared vocabulary, naming, error shape, units, date and number formats>
- <Reference component to copy when adding a similar one: `path/to/module`>

## Interfaces

Keep the rows that apply.

| Interface | Decide here |
|---|---|
| UI | <Key flows; empty, loading and error states; accessibility level> |
| API | <Resource naming, versioning, error format, compatibility promise> |
| CLI | <Command shape, exit codes, stdout for data and stderr for messages> |
| ML pipeline | <Stage contracts, schemas, reproducibility, where artifacts go> |
| Library | <Public surface, typing, deprecation policy> |
| Agent or MCP server | <Tool names and granularity, output limits, failure messages> |
