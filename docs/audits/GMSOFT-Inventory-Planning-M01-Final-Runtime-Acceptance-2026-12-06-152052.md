# GMSOFT Inventory Planning

## Phase 5.4 · Final M01 Runtime Acceptance

6 December 2026 · Europe/London (GMT) · Inventory Planning 2.0.0.0

**M01 verdict: Conditional pass. Phase 5.4 blocked at preflight.**

The runtime target is the existing disposable `gso-m01-bc29` container. The prior validation identified Business Central 29.1.57326.58275 GB, platform 29.0.58113.0, tenant `default`. Live identity and package installation could not be confirmed during this attempt.

## Preflight and reused evidence

- **Host memory.** The Windows Available MBytes counter read 9,626 at 15:20:02 and 9,602 at the second preflight sample. Both readings exceeded the 4 GB pause threshold. Continuous sampling is required during live execution. No runtime workload was dispatched.
- **Container access.** The user reported all three containers healthy. This session received access denied on the Windows Docker named pipes and could not independently verify health. HTTP and HTTPS connection attempts to the disposable web client failed by hostname and by its resolved IPv4 address. No container was changed.
- **Repository.** `main` at `0e619d94ecba24dddf4f543b2b2465a5c0c49504`. The index and unstaged diff fingerprints match Claude’s review. The staged diff is empty and Git whitespace checks passed. The current snapshot covers 105 readable files and the two pre-existing tracked documentation deletions.
- **Automated tests.** Reused the verified 19/19 focused and 273/273 full run. The full run had zero failures, skips, or duplicates. The previous package-to-source comparison covered 28 application and 12 test AL files. Claude reported zero blocking and seven non-blocking findings. The automated suite was not rerun.

## Package fingerprints

The retained binaries match the recorded SHA-256 values. Package IDs below are from the previous verified deployment. Current installation, synchronization, and runtime identity remain unverified.

- **Inventory Planning 2.0.0.0**  
  Package ID `c73ae33b-9e23-48a4-9f5a-c10fca4fce8e`  
  SHA-256 `893B30869BBB7D3B6F561B3122726733FFA3252F620201D587C714E267D92924`
- **Inventory Planning Tests 2.0.0.0**  
  Package ID `84626f6a-5211-44c3-bb04-ae3684edffb3`  
  SHA-256 `A3F569139F361B8E12F0AAB6B3C6AFC7179FF653BE1FF6A487B8C198DE06748C`

## Sequential acceptance gates

1. **Native web client · Open.** Run Item List Calculate All and Advise Policy, Item Card Advise Policy, and Worksheet Apply Selected in en-US and one translated locale. Verify substituted text, default No with Enter and Esc, cancellation without writes, and expected writes and logs on Yes for single and multiple selections where supported.
2. **Real Job Queue · Open.** With the task scheduler enabled, run real entries for `ALL`, `ADVISOR`, and an invalid parameter. Capture status, error message, retry behavior, write checks, and telemetry for valid runs.
3. **Concurrency, locking and cache · Open.** Exercise bulk apply while a second session edits an in-scope item. Capture update-lock waits and timeouts, the 100-item checkpoint under contention, and any deadlocks. Warm the cache in one session and verify identity after a rename and number reuse in the other.
4. **Performance · Open.** Measure Run All and Advise on at least 1,000 items and on a larger catalogue. Record elapsed time, SQL reads including identity-check overhead, checkpoint frequency, and session cache memory.
5. **GSO - USER permissions · Open.** Exercise the four actions with a user assigned only `GSO - USER`. Record effective permissions and results.

## Resumption conditions and sources

Confirm access to the Windows engine and disposable web client, then verify live health and installed package identities and hashes. Execute one gate at a time. Pause safely if host available RAM falls below 4 GB or any container becomes unhealthy. `ctl29` and `bcsandbox` were untouched. No source change, commit, push, package installation, or M02 work occurred during this attempt.

Evidence sources are Claude’s Phase 5.3.3 independent review (`144723`) and the Phase 5.3.2 runtime corrections report (`135452`), both dated 6 December 2026 in `docs/audits`. The audit used bc-product-auditor-medium v1.2 without subagents. The native reasoning setting could not be verified or changed in this session.