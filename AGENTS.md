# Coding conventions

- Follow the surrounding code and the explicit steps in `R/sap_import_export.R`.
- Prefer small functions with one purpose, descriptive names, and short comments
  separating the main steps. Use explicit `return()` where it aids readability.
- Use native pipes and `purrr` verbs instead of `lapply()` or `vapply()`.
- Validate public inputs at exported functions or through their shared
  constructors. Keep the `validateInput()` / `validateObject()` pattern for
  package-defined objects.
- Internal conversion helpers should convert representations without repeating
  validation already handled by constructors. Trust external classes to have
  been validated by the package that defines them. Reconstruct raw imported
  objects through those constructors once.
- Add validation for real public input requirements. Avoid defensive branches
  for hypothetical internal states or malformed implementation metadata.
- Test public behavior through exported functions. Avoid direct helper error
  tests, implementation-detail assertions, and speculative schema mocks.
