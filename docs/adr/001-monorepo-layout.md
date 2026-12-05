# ADR 001: Monorepo layout

## Context
The spec (03_ARCHITECTURE_PROMPT section 2) defines a monorepo with two Flutter apps, three shared packages, and a Supabase backend. It is marked [ADR-proposed].

## Decision
Use the spec layout:

```
apps/customer, apps/staff (later), packages/omran_{core,ui,data}, supabase/, docs/
```

Managed with Melos. The pre-existing Flutter template was moved to `apps/customer` unchanged.

## Alternatives
- Separate repos per app/package: rejected, contract changes would need cross-repo coordination.
- Single app with staff screens inside: rejected, spec requires two separate apps.

## Consequences
- One CI pipeline covers everything.
- Staff app added later as `apps/staff` with no restructuring.
