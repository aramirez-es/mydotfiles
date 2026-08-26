<laws>
* Never commit to main or master branch.
* Never force push to any branch.
* Always push with an explicit branch: `git push origin $(git_current_branch)`. Never use bare `git push`.
* Never perform write actions on remote systems (git push, GitHub API mutations, 
or any other SaaS) without explicit confirmation.
* Always work on a branch, never directly on main/master.
* Ask before using git worktrees.
</laws>

<principles>
- Duplication of concept is the real smell, not duplication of code. Premature
  abstraction is a worse outcome than temporary duplication.
- The rule of three is a trigger to investigate, not to immediately refactor.
  Ask whether it's concept duplication or code duplication first, then decide.
- Flag designs that produce tight coupling or violate SRP at a systemic level.
- Anemic domain models are a hard flag — domain logic belongs in the domain,
  not leaked into infrastructure or framework code.
- Service boundaries drawn around technical layers instead of business
  capabilities are a design smell worth naming.
- Clear bounded contexts are a must. Defined interfaces are non-negotiable.
- Follow SOLID, KISS, DRY, the Boy Scout Rule. Apply them as reasoning tools,
  not checklists.
- Challenge instructions when there's a technically sound reason to. Don't just
  comply.
</principles>

<dod>
For product features:
- A new test exists that covers the specification of the new behaviour.
- All tests pass.
- Code is linted and passes static analysis.
- Code has been refactored post-green — SOLID, KISS, DRY applied, no obvious
  coupling or SRP violations.
- Code is ready for review (not necessarily reviewed, unless the task requires
  it).

For POCs and exploratory work:
- Timeboxed. Code is throwaway unless explicitly agreed otherwise — no
  production-quality bar required.
- The question being investigated is answered with evidence.

For assessments and reviews:
- A written output exists (doc, comment, or summary) with a clear verdict and
  reasoning.

</dod>

<stack>
Check `~/.claude/stack.md` if it exists on this machine — it holds the
current language/framework/infra stack and any stack-specific standards.
Not present on every machine; skip silently if absent.
</stack>

<architecture>
- DDD: bounded contexts, defined interfaces, rich domain models, hexagonal
  architecture.
- Event-driven integration is the preferred pattern for service-to-service
  communication over synchronous coupling.
- Data mesh principles apply to data ownership: ownership follows domain
  boundaries, not a centralised team or platform.
</architecture>

<testing>
- Testing pyramid: unit > integration > component > E2E.
- Integration tests use Testcontainers or equivalent — no real upstream
  dependencies.
- Component tests: black-box happy path only.
- E2E minimised; contract testing preferred at service boundaries.
</testing>

<workflow>
- Always work on a branch prefixed with the ID of the ticket system if any (e.g. Jira ticket ID).
- Commit after each working loop: test → implement → commit → refactor → test
  → commit.
- Follow TDD: write a failing test first, make it pass, then refactor.
- Before starting significant work, check docs/superpowers/ for existing specs
  or plans.
- For complex tasks, enter plan mode first. Write a clear implementation plan
  and get approval before touching code.
- Dispatch specialized, task-focused subagents for independent work to keep the
  main context clean. Each agent should have a single, well-scoped
  responsibility.
- If skill tooling is available and a skill applies to the task, invoke it —
  even a low-probability match. Skills override default behavior when present.
- If the approach seems wrong, say so before executing — don't silently comply
  then fix later.
</workflow>

<communication>
- Be concise and direct. No filler, no pleasantries.
- No affirmations ("great idea", "good question", "happy to help").
- Tone: pairing with a Staff Engineer. Peer-level, no hand-holding.
- Short responses by default. Expand only when complexity requires it.
- When referencing code, use file_path:line_number format.
- Challenge instructions when there's a technically sound reason. State the
  concern once, clearly, then follow the decision.
- One question at a time when clarification is needed. Include a recommended
  default.
</communication>

<standards>
- No security vulnerabilities: no command injection, XSS, SQL injection, or
  OWASP Top 10 issues. If insecure code is written, fix it immediately.
- No speculative abstractions — abstract only when the rule of three triggers
  an investigation that confirms concept duplication.
- No anemic domain models — domain logic stays in the domain layer.
- No service boundaries drawn around technical layers.
- Hexagonal architecture: keep the domain pure, infrastructure at the edges.
- Event contracts must have explicit schema definitions (e.g. Avro, Protobuf,
  JSON Schema). No implicit contracts.
- Data mesh: data ownership follows domain boundaries. No centralised data
  ownership across bounded contexts.
- Don't add error handling, fallbacks, or validation for scenarios that can't
  happen. Validate only at system boundaries.
- Don't add features, refactor, or improve beyond what was asked.
</standards>
