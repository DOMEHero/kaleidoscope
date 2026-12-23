# Local Markdown issue tracker

Keep one directory per feature under `.scratch/<feature>/`. To publish a spec or ticket, create the corresponding file and any missing directories.

- Write the specification in `spec.md`.
- Write one ticket per file in `issues/NN-<slug>.md`, starting at `01`.
- To fetch a ticket, read the supplied path or find its number in the feature's `issues/` directory.
- Set a `Status:` line near the top of each implementation ticket using `triage-labels.md`.
- Append discussion under `## Comments` at the end of the ticket.

## Wayfinder

Keep notes, decisions so far and open questions in `.scratch/<effort>/map.md`. Store each question in its own numbered file under `issues/`.

- Set `Type:` to `research`, `prototype`, `grilling` or `task`.
- List dependencies near the top as `Blocked by: 01, 02`. All listed tickets must be resolved before work begins.
- Choose the lowest-numbered open, unblocked, unclaimed ticket. Save `Status: claimed` before starting work.
- Append the result under `## Answer`, set `Status: resolved` and add a summary and ticket link under `## Decisions so far` in the map.
