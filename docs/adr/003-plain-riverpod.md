# ADR 003: Plain Riverpod providers (no codegen)

## Context
The architecture prompt proposes `flutter_riverpod` + `riverpod_generator`. Codegen adds `build_runner` to every change.

## Decision
Use `flutter_riverpod` with handwritten providers. Repositories stay pure classes; providers wire them.

## Consequences
- Simpler diffs, no generated files in review.
- Slightly more manual provider code.
