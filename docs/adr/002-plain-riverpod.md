# ADR 002: Plain Riverpod providers (no codegen)

## Context
The architecture prompt proposes `flutter_riverpod` + `riverpod_generator`. Codegen adds `build_runner` to every change and slows iteration.

## Decision
Use `flutter_riverpod` with handwritten providers. Repositories stay pure classes; providers wire them.

## Alternatives
- `riverpod_generator`: more boilerplate generation, extra build step. Revisit if provider count grows large.

## Consequences
- Simpler diffs, no generated files in review.
- Slightly more manual provider code.
