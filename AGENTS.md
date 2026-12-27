# TenantShield RAG — Repository Engineering Rules

Read [`docs/specs/IMPLEMENTATION_PLAN.md`](docs/specs/IMPLEMENTATION_PLAN.md) before implementing any milestone (`M0`–`M5`).

## Core Invariants
1. **Database-Enforced Multi-Tenancy (Zero-Trust RLS):**
   - Enable RLS on every table in exposed schemas.
   - Authorize strictly via server-controlled `auth.jwt() -> 'app_metadata'` (`tenant_id`, `clearance_level`) wrapped in `(select ...)` (`initPlan` caching) with explicit `TO authenticated` clauses — NEVER trust user-editable `user_metadata` or deprecated `auth.role()`.
   - Retrieval RPCs (`hybrid_rag_search`) MUST use `SECURITY INVOKER` (never `SECURITY DEFINER`, except in explicitly labeled red-team anti-pattern benchmarks isolated from production paths).
2. **LLM & Context Security:**
   - Isolate retrieved chunks inside `<untrusted_chunk>` XML delimiters.
   - Redact PII (CPF, CNPJ, email, API tokens) before embedding/prompting.
   - Keep static system rules first for Prefix Caching (`>65%` cacheable prefix).
   - Block unverified citations and Markdown image/link exfiltration beacons.
3. **Zero Secrets & Perpetual R$ 0.00 Cost:**
   - Never commit API keys, service-role keys, or `.env*` files. Never expose `GEMINI_API_KEY` or `SUPABASE_SERVICE_ROLE_KEY` via `VITE_` client variables.
   - Maintain deterministic SHA-256 Replay Cache so full tests, benchmarks, and UI run 100% offline at zero API cost.
4. **TDD & Code Quality:**
   - Follow RED -> GREEN -> REFACTOR with `>= 80%` coverage (`Vitest`) + `Playwright` E2E.
   - TypeScript `strict` mode, immutable data structures (`readonly`), small focused modules (`< 400` lines).
   - Anti-AI Design UI: Zinc dark surfaces (`#09090b` / `#18181b` / `#27272a`) + Forest Emerald accent (`#059669`), `Inter` + `JetBrains Mono` (`tabular-nums`).
