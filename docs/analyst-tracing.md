# Tracing the AI analyst

Every analyst call (verdict, question, case narrative) is one OpenTelemetry trace, so one slow, failed or costly case can be opened and read step by step.

| Span | When | Attributes |
|---|---|---|
| `analyst.verdict`, `analyst.answer`, `analyst.narrative` | One per call, the root | `analyst.answered`; `analyst.action` and `analyst.grounding` (verdict only); `analyst.skipped` with the guard's reason; the error status when the call failed |
| `generate_content <model>` | One per model call, so a retry or a fallback is its own span | `gen_ai.request.model`, `gen_ai.usage.input_tokens`, `gen_ai.usage.output_tokens` (thinking tokens included, they are billed as output), `error.type` (HTTP status or the exception class) |

The `gen_ai.*` names follow OpenTelemetry's GenAI conventions, whose status is still Development, so they may change.

**What is never recorded:** the case facts, the prompt and what the AI wrote. A test checks this on the finished spans.

## Where the traces go

| Destination | Switched on by | Used for |
|---|---|---|
| The JSON log, one `"event":"span"` line per span | production, or `LOG_FORMAT=json` | the live site: filter the Render log by `trace_id`, or by `request_id` to see the request it belonged to |
| Any OpenTelemetry backend | `OTEL_EXPORTER_OTLP_ENDPOINT` | Jaeger locally and in the `AI traces` workflow |

With neither, the tracing calls do nothing. Locally:

```bash
docker run --rm -p 4318:4318 -p 16686:16686 jaegertracing/jaeger:2.23.0
OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:4318 bin/rails ai:trace   # 12 real calls, needs GEMINI_API_KEY
```

Then open <http://localhost:16686>, or save `/api/v3/traces` for the service to a file (the query is in `.github/workflows/ai-trace.yml`) and run `TRACES=<file> bin/rails ai:trace_report`.

## Measured (2026-12-31)

12 verdicts on held-out cases with production's settings and the live demo's model at the time, `gemini-3.5-flash-lite`, from a GitHub Actions runner. One call was given a timeout too short to answer, to see whether the trace alone shows a failure.

| | |
|---|---|
| Median time per verdict | 1,036 ms |
| Slowest | 1,174 ms |
| Cost per answered verdict | $0.00087 on average, $0.00104 at most |
| Failed | 1, the planted one |

What the report printed for the slowest and the failed call:

```text
slowest:
  analyst.verdict: 1174 ms, review
    generate_content gemini-3.5-flash-lite: 1174 ms, 421 in, 316 out

failed:
  analyst.verdict: 92 ms, Gemini request failed: Net::ReadTimeout
    generate_content gemini-3.5-flash-lite: 92 ms, Net::ReadTimeout
```

The model call is all of the time. Output is priced at more than eight times the input, so the wording costs more than the facts: in the slowest call, 316 output tokens cost six times as much as 421 input tokens.

## The same run on `gemini-3.1-flash-lite` (2027-01-01)

Median 1,015 ms, 95th percentile 1,212 ms, $0.00059 on average per answered verdict (11 answered, 1 planted failure). The demo moved to this model the same day.

## Limits

- 12 calls in one sitting from one place. The figures say nothing about a busy hour or the live server's network.
- The cost is what the calls would cost at the paid price read on 2026-12-31 (`AiEval::TraceReport::PRICES`). The demo runs on the free tier and pays nothing. A model without a listed price stops the report instead of being guessed.
- Traces stay in the log for as long as the host keeps it. There is no dashboard and no alert.
