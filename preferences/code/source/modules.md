# Modules

- Start with the existing implementation and conventions. Fix the cause
  in the smallest coherent place. Consolidate duplicate behavior when
  it reduces maintenance and preserves the behavior callers rely on.
- Group implementation, documentation, and tests by domain under `src/`,
  `docs/`, and `tests/` where the project uses them. Keep required
  framework paths and public entry points.
- Give each maintained file one responsibility. Aim for about 200 lines.
  During an Alignment pass, the limit is 200 physical lines per in-scope
  hand-maintained source, documentation, or test file. Split along
  responsibility boundaries. Exclude generated and vendored files.
- Keep `unsafe` code small. Document the conditions that make it safe.
