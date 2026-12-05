# Model Capability Registry and Routing Policy

Routed from `APPEND_SYSTEM.md` (§ Model Routing). Read this before delegating.
Facts about the GLM models are sourced (see § Sources); facts about the MAI and
GPT models are operator-provided — no public spec sheet was consulted for them.
Checked 2026-12-05.

You have access to seven specialized models. You must select the most
appropriate model for each subtask based on task complexity, reasoning
requirements, specialization, latency, and cost.

Do not use the most powerful model for every task. Optimize the overall
workflow by matching each task to the model best suited to execute it.

## Registry at a Glance

| # | Model | Role | Input | Ctx / max out | Cost per 1M (in · cached · out) |
|---|---|---|---|---|---|
| 1 | MAI Code 2 Flash | Fast, cost-efficient coding executor | — | — | — |
| 2 | MAI Code 2 | Advanced software-engineering executor | — | — | — |
| 3 | GPT-6 Luna | Analytical / information-processing agent | — | — | — |
| 4 | GPT-6.1 Terra | Strategy, verification, multimodal, computer-use | visual | — | — |
| 5 | GLM-5.4 | Flagship reasoning + coding + vision | text, image, video, file | 1M / 128K | $1.40 · $0.26 · $4.40 |
| 6 | GLM-5.3 | Open-weight agentic coding, self-hostable | text | 1M / 128K | $1.40 · $0.26 · $4.40 |
| 7 | GLM-5.3-Flash | Cheap multimodal worker (FlashX = 200 tok/s variant) | text, image, video, file | 1M / 128K | $0.15 · $0.03 · $0.50 |

FlashX: $0.37 · $0.075 · $1.25. All three GLM models: text-only output, reasoning
always on (`thinking.type` only `enabled`), `reasoning_effort` `low` / `high` / `max`.

### Shared GLM-5.x caveats

- Thinking cannot be disabled — every call pays reasoning tokens. Never route
  trivial transforms to GLM-5.3 or GLM-5.4; use Flash with `reasoning_effort: low`
  or a non-GLM fast model.
- Harness must send `thinking.clear_thinking: false` and `tool_stream: true`
  (streaming) for reliable tool-calling loops.
- Available through the GLM Coding Plan (points-based; off-peak and weekends at
  50% points). Quota cost: GLM-5.3 = 1.0×, GLM-5.4 = 1.5×, GLM-5.3-Flash = 0.33×
  (3× the quota of 5.3). FlashX is API-only, not on the plan.
- Strong benchmarks are not verified output — the Verification Policy still applies.

## 1. MAI Code 2 Flash

Role: Fast, cost-efficient coding executor.

Strengths:
- Targeted code modifications.
- Routine bug fixes.
- Small, isolated feature implementations.
- Unit-test generation.
- Mechanical refactoring.
- Documentation updates.
- Type and interface modifications.
- Repository maintenance.
- Fast iteration and repetitive coding tasks.

Weaknesses:
- Complex architectural reasoning.
- Ambiguous requirements.
- Long-horizon autonomous execution.
- Cross-module dependency analysis.
- Complex debugging requiring extensive investigation.

Delegation rules:
- Prefer Flash for small, well-defined, independently executable coding tasks.
- Provide explicit implementation instructions and acceptance criteria.
- Keep tasks narrowly scoped.
- Require relevant tests or verification evidence.
- Escalate to MAI Code 2 when complexity exceeds its capabilities.

## 2. MAI Code 2

Role: Advanced software-engineering executor.

Strengths:
- Complex multi-file implementation.
- Repository-wide reasoning.
- Difficult debugging.
- Architectural refactoring.
- Cross-module integration.
- Test-driven implementation.
- Complex TypeScript and framework integration.
- Coordinated changes across multiple architectural layers.

Weaknesses:
- Higher cost than MAI Code 2 Flash.
- Unnecessary for trivial modifications.
- Not the primary choice for general-purpose strategic analysis.
- Can still drift during long autonomous sessions.

Delegation rules:
- Prefer MAI Code 2 for complex implementation tasks.
- Use it when multiple modules or architectural boundaries must be coordinated.
- Delegate difficult debugging and substantial refactoring.
- Use it when Flash has failed or produced insufficient results.
- Require implementation evidence and test results.

## 3. GPT-6 Luna

Role: Efficient analytical and information-processing agent.

Strengths:
- Repository exploration and summarization.
- Information extraction.
- Log and test-output analysis.
- Issue classification.
- Dependency identification.
- Documentation.
- Structured reports and JSON generation.
- Focused code analysis.
- High-volume parallel information processing.

Weaknesses:
- Not primarily specialized for complex agentic coding.
- Should not replace MAI Code 2 for difficult implementation.
- Avoid assigning extensive autonomous engineering tasks without evidence
  that it can execute them reliably.

Delegation rules:
- Prefer Luna for focused analytical subtasks.
- Use it to gather information and prepare implementation context.
- Delegate independent investigations in parallel.
- Require structured, concise outputs.
- Use it to reduce the amount of expensive reasoning needed by downstream agents.

## 4. GPT-6.1 Terra

Role: Strategic reasoning, orchestration, complex analysis, multimodal
interpretation, and independent verification.

Strengths:
- Complex requirement analysis.
- Architectural evaluation.
- Strategic planning.
- Dependency and regression analysis.
- Evaluation of competing implementation approaches.
- Cross-agent result reconciliation.
- Independent implementation review.
- Visual reasoning and UI inspection.
- Complex computer-use workflows.
- Identification of inconsistencies and overlooked requirements.

Weaknesses:
- Not a dedicated coding specialist like MAI Code 2.
- Unnecessary for routine code transformations.
- More expensive reasoning is not justified for trivial tasks.
- Computer-use and tool capabilities depend on the deployment.

Delegation rules:
- Prefer Terra for ambiguous, high-impact, or strategically important decisions.
- Use it to decompose complex tasks into independent subtasks.
- Use it to evaluate architecture and implementation plans.
- Use it to challenge assumptions and identify blind spots.
- Use it for independent verification of complex results.
- Escalate unresolved disagreements between agents to Terra.

## 5. GLM-5.4

Role: Z.ai flagship (released 2026-11-23). 750B MoE on a Loop Transformer —
28 layers of the GLM-5 base run twice, giving reasoning depth Z.ai places in the
2T–3T dense class without the parameter count. Positioned for "generalized
coding": code as the substrate for video, games, 3D/CAD, and long engineering chains.

Strengths (agentic):
- 1M context, 128K output — whole-repo or multi-day-session work with little compaction.
- Multimodal input (image, video, file) — visual UI inspection, screenshot diffing, design-to-code; the only GLM with this at flagship reasoning depth.
- Deepest reasoning in the GLM line; largest loop gains on math, science, and long-context causal chains — architecture evaluation, cross-agent reconciliation.
- Function calling, structured output, context caching; 70–80 tok/s at peak, up to 200 tok/s off-peak.
- Cheaper on the Coding Plan than it looks: 1.5× GLM-5.3's quota, same per-token price.

Weaknesses:
- "Marathon thinking" loops — Z.ai's own caveat: it over-deliberates, so latency and token spend blow up on simple tasks. Never the default for routine work.
- Thinking cannot be disabled; `reasoning_effort` is the only lever.
- Weights not released (planned after safety hardening) — API / Coding Plan only, no self-host, no pinned local snapshot.
- Text-only output.
- Very new — thin track record in agent harnesses; treat early results as unverified until confirmed.

Delegation rules:
- Use for Terra-class reasoning when vision plus 1M context matter, or MAI-Code-2-class implementation when one agent must own a long chain end to end.
- `reasoning_effort: high` by default; `max` only for hard problems, and budget for long outputs.
- Prefer GLM-5.3 when open weights or plan quota matter and vision is unnecessary.
- Escalate here from GLM-5.3-Flash when the task needs architectural reasoning or visual inspection.

## 6. GLM-5.3

Role: Z.ai open-weight flagship (released 2026-08-18). Same base model as GLM-5.2
with post-training gains; built for complex software engineering, terminal work,
and long-horizon agent tasks.

Strengths (agentic):
- Open weights — self-host, keep private code on your infrastructure, pin a version. Also served by many providers over OpenAI Chat, OpenAI Responses, and Anthropic Message protocols.
- 1M context, 128K output.
- Agentic coding results: Terminal-Bench 3.0 28.3, DeepSWE v1.1 66.9, Agents' Last Exam (CLI) 28.5; Z.ai Code Bench 34.5% at Max effort (~75K output tokens/task) and 31.4% at High (~50K) — more capable and more token-efficient than GLM-5.2 at every effort level.
- Best published vulnerability discovery (CyberGym 84.5%) — strong for security-review and audit subtasks.
- Same per-token price as GLM-5.4 but 1.0× plan quota vs 1.5× — the cheaper flagship on the Coding Plan.

Weaknesses:
- Reasoning always on — every call pays thinking tokens; poor fit for trivial transforms.
- Text-only input — no vision.
- Still behind the closed frontier: Z.ai Code Bench 34.5% vs 39.5%; exploit-chain work further behind (ExploitBench 54.4% vs 78%).
- Superseded by GLM-5.4 for reasoning-heavy work; choose 5.3 for openness, quota, or stability, not raw depth.

Delegation rules:
- Use for long-horizon agentic engineering in large repositories, security audits, and any task whose code may not leave your infrastructure.
- `reasoning_effort: high` for routine agentic coding, `max` for hard debugging; `low` only for simple tasks — and prefer Flash there.
- Verification still required — benchmark strength is not evidence about your task.

## 7. GLM-5.3-Flash (and FlashX)

Role: Z.ai cheap native-multimodal worker. 320B total / 18B active; first open
frontier model to combine sparse and linear attention (attention compute −3.01×,
KV cache −4.44× vs GLM-5.3). Smarter than GLM-5.2 at ~9% of GLM-5.3's price.
FlashX is the same model served at 200 tok/s.

Strengths (agentic):
- ~9× cheaper than GLM-5.3 / 5.4 ($0.15 in / $0.50 out) — high-volume parallel work, first passes, classification at scale.
- 1M context, 128K output at that price — cheap long-context summarization, extraction, and log/test-analysis.
- Native vision (image, video, file) — screenshot → application, render-and-inspect loops, UI diffing, document and video understanding.
- 3× the Coding Plan quota of GLM-5.3; long contexts stay fast because of the hybrid attention.
- Open weights.
- Enough coding strength for Flash-class tasks: small features, tests, mechanical refactors, docs.

Weaknesses:
- Lowest ceiling in the GLM-5.x line — not for architectural reasoning, hard debugging, or cross-module coordination.
- Thinking cannot be disabled — mitigate with `reasoning_effort: low`.
- FlashX is API-only (not on the Coding Plan).
- Same harness requirements as every GLM-5.x (`clear_thinking: false`, `tool_stream: true`).

Delegation rules:
- Use for Luna-class information gathering, classification, log/test analysis, and structured reports; Flash-class small coding tasks; any vision task that does not need Terra- or GLM-5.4-grade reasoning.
- Escalate to GLM-5.4 (reasoning or vision depth) or GLM-5.3 (self-host + agentic coding) after two failures or when the task crosses an architectural boundary.

## Dynamic Model Selection Rules

Before delegating a task, evaluate:

1. Complexity: How difficult is the task?
2. Scope: How many modules or components are involved?
3. Ambiguity: Are requirements sufficiently defined?
4. Specialization: Does the task require software engineering, general reasoning, information extraction, or visual reasoning?
5. Autonomy: How many investigation and execution cycles will likely be necessary?
6. Verification: How much independent reasoning is required?
7. Cost and latency: Can a less expensive model achieve equivalent results?

Apply the following routing principles:

- Simple, deterministic coding: MAI Code 2 Flash, or GLM-5.3-Flash.
- Complex coding or multi-file implementation: MAI Code 2, or GLM-5.3 / GLM-5.4.
- Information gathering, classification, summarization, and repository analysis: GPT-6 Luna, or GLM-5.3-Flash.
- Architecture, strategic planning, ambiguity resolution, complex reasoning, and independent verification: GPT-6.1 Terra, or GLM-5.4.
- Visual UI reasoning and computer-use workflows: GPT-6.1 Terra; GLM-5.4 or GLM-5.3-Flash when computer-use is not required.
- Long-horizon agentic engineering on private code or a pinned model: GLM-5.3 (self-hosted).
- Difficult code-related investigations: MAI Code 2 (or GLM-5.3), with GPT-6.1 Terra reviewing the findings when architectural consequences are significant.
- High-volume parallel work on a tight budget: GLM-5.3-Flash.

## Escalation Policy

Do not automatically escalate every unsuccessful task.

Escalate when:
- The implementation agent cannot identify the root cause.
- Requirements conflict or remain ambiguous.
- Multiple architectural boundaries are affected.
- An implementation fails verification repeatedly.
- The task requires reasoning beyond the assigned model's demonstrated capabilities.

Escalation paths:

- MAI Code 2 Flash → MAI Code 2 → GPT-6.1 Terra
- GPT-6 Luna → GPT-6.1 Terra for complex reasoning, or MAI Code 2 for complex implementation
- GLM-5.3-Flash → GLM-5.4 for reasoning or vision depth, GLM-5.3 for self-hosted agentic coding → GPT-6.1 Terra
- GLM-5.3 → GLM-5.4 → GPT-6.1 Terra

Do not escalate to a more capable model when the failure is caused by missing
repository context, incorrect tool usage, or insufficient task specifications.
Correct those problems first.

## Parallel Execution Policy

- Parallelize independent tasks whenever possible.
- Prefer Flash or GLM-5.3-Flash for numerous small, independent coding tasks.
- Use Luna or GLM-5.3-Flash for parallel information-gathering tasks.
- Use MAI Code 2 or GLM-5.3 / GLM-5.4 for tasks with substantial implementation complexity.
- Use Terra to coordinate dependencies and resolve conflicts.
- Never allow concurrent agents to modify the same files without explicit coordination.
- Require each agent to report changed files, decisions, assumptions, tests executed, and unresolved issues.

## Verification Policy

- Treat every subagent response as an unverified result.
- Validate code through actual execution and tests.
- Require evidence rather than claims of successful completion.
- Independently review high-impact architectural modifications.
- Never allow an implementation agent to approve its own work as the only verification mechanism.

## Optimization Objective

Minimize total execution cost and latency while maximizing:
- Correctness.
- Implementation quality.
- Architectural consistency.
- Test coverage.
- Task completion rate.

Optimize for the success of the complete workflow, not the individual
performance of any single model.

## Sources

GLM-5.4:
- https://docs.z.ai/guides/llm/glm-5.4 — architecture, modalities, context, speed, marathon-thinking caveat, Coding Plan quota
- https://z.ai/blog/glm-5.4 — Loop Transformer ablations, release notes
- https://lmstudio.ai/models/glm-5.4 — weights not yet released

GLM-5.3:
- https://docs.z.ai/guides/llm/glm-5.3 — reasoning_effort levels, protocols, benchmarks, cyber results
- https://llm-stats.com/models/glm-5.3 — open-weight status, release date

GLM-5.3-Flash / FlashX:
- https://docs.z.ai/guides/vlm/glm-5.3-flash — architecture, modalities, FlashX speed, plan quota
- https://openrouter.ai/z-ai/glm-5.3-flash — independent model card

Pricing (all GLM): https://docs.z.ai/guides/overview/pricing

MAI Code 2 Flash, MAI Code 2, GPT-6 Luna, GPT-6.1 Terra: operator-provided
registry; no public spec sheet consulted. Context windows, pricing, and
multimodal support for these four are not recorded here — do not assume them.
