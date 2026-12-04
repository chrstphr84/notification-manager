# Project working agreements

- Current project name and directory: notification-manager.
- Treat CAPABILITY-MAP.md as approved; module specifications are draft until approved.
- Use applicable Agent Skills. Follow specification → approval → plan → approval → implementation gates.
- Write original Swift 6 code. Use official documentation to verify API behavior; never copy or adapt external project or online code. Standard license text is not application code.
- Prefer platform frameworks, strict concurrency, explicit errors, bounded operations, and minimal dependencies. Isolate unavoidable C interoperability and review its lifetime and type checks.
- The early Notification Center probe is read-only. Never perform AX actions, write remote AX attributes, simulate input, inspect private notification databases, or claim cleanup works from inspection alone.
- Never commit notification content, screenshots, credentials, or local reports. Use ignored local-only/ for private working material.
- Every implementation milestone includes appropriate tests, runtime evidence or an explicit unverified status, a clean-code review, and a CHANGELOG.md entry. Bundle the changelog in the future app.
- Use small commits and annotated version tags at reviewed milestones. Verify the remote and staged content before pushing. Never overwrite remote history or move published tags.
