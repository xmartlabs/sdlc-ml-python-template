# Security design

> **Status: TEMPLATE** — not filled in; agents skip it. Optional: delete this line once
> the content is real, delete sections that do not apply, or delete the file.

To report a vulnerability, follow the root [`SECURITY.md`](../SECURITY.md), not this
page. Read this one before changing authentication, permissions, data handling,
secrets, or anything that reaches an external service. Never write a real secret,
hostname or personal record here.

## Protected assets

- <Asset> — <what happens if it leaks, changes or disappears>

## Trust boundaries and information flows

- <From> → <to>: <data that crosses, how it is authenticated and validated>
- _Example: "Uploaded CSV → parser: untrusted; validated against the schema first."_

## Threat model

| Threat | Mitigation | Accepted residual risk |
|---|---|---|
| <Who could do what> | <Control, and where it lives> | <Risk, owner> |

## External services

- <Service> — <purpose, data sent, credential used, environments allowed>

## Sensitive actions

- <Deploy, delete, pay, send, publish> — <who approves it, and how>

## Agent and tool permissions

- Allowed without asking: <read-only commands, test environment>
- Ask first: <network writes, schema changes, new MCP servers>
- Never: <production data, credential stores>

## Secrets and private data

- <Where secrets live and how code reads them>
- <Which data is private, and how test data is made safe>
