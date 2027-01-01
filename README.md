<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/logo-dark.png">
    <img src="docs/images/logo.png" width="300" alt="Sentrix logo">
  </picture>
</p>

<h1 align="center">Fintech Fraud Detection</h1>

<p align="center">
  PayPal payments, judged by AI before the money moves.<br>
  Rules, a trained model and an AI analyst check every authorized payment: safe ones are <b>captured</b>, doubtful ones wait for a <b>person</b>, the rest are <b>voided</b>, and every decision is on record.
</p>

<p align="center">
  <a href="https://fintech-fraud-detection-aryan.vercel.app/tour"><strong>Live demo</strong></a>
  &middot;
  <a href="https://youtu.be/UKqsBzFi81M">Demo video</a>
  &middot;
  <a href="#try-it-live">Demo login</a>
  &middot;
  <a href="#how-it-works">How it works</a>
  &middot;
  <a href="#run-it-locally">Run locally</a>
  &middot;
  <a href="backend/public/openapi.yaml">API reference</a>
</p>

<p align="center">
  <a href="https://github.com/A-RYAN-1/fintech-fraud-detection/actions/workflows/ci.yml"><img src="https://github.com/A-RYAN-1/fintech-fraud-detection/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/Rails-8.1-D30001?logo=rubyonrails&logoColor=white" alt="Rails 8.1">
  <img src="https://img.shields.io/badge/PostgreSQL-16-4169E1?logo=postgresql&logoColor=white" alt="PostgreSQL 16">
  <img src="https://img.shields.io/badge/jobs-Solid%20Queue-555555" alt="Solid Queue">
  <img src="https://img.shields.io/badge/React-19-61DAFB?logo=react&logoColor=black" alt="React 19">
  <img src="https://img.shields.io/badge/TypeScript-5-3178C6?logo=typescript&logoColor=white" alt="TypeScript">
  <img src="https://img.shields.io/badge/API-Render-46E3B7?logo=render&logoColor=black" alt="API on Render">
  <img src="https://img.shields.io/badge/frontend-Vercel-000000?logo=vercel&logoColor=white" alt="Frontend on Vercel">
</p>

<p align="center">
  <a href="https://fintech-fraud-detection-aryan.vercel.app/tour">
    <img src="docs/images/sentrix-tour.png" width="90%" alt="The public tour: PayPal payments checked before the money moves, live counts from the demo and an example of a held payment">
  </a>
</p>

<p align="center">
  <a href="https://fintech-fraud-detection-aryan.vercel.app/tour">
    <img src="docs/images/sentrix-case.png" width="90%" alt="A held payment in the review queue: rules, model and AI analyst side by side, the analyst's answer to Why this verdict, and capture or void buttons">
  </a>
</p>

<p align="center">
  <a href="https://youtu.be/UKqsBzFi81M">
    <img src="https://img.youtube.com/vi/UKqsBzFi81M/hqdefault.jpg" width="40%" alt="Watch the 3 minute demo video on YouTube">
  </a>
  <br><sub>Demo video, 3:00: one purchase through a customer, a reviewer and an admin on the PayPal sandbox, then agents, rule changes and the feedback loop. Synthetic voice.</sub>
</p>

<p align="center"><sub>Last updated: 2027-01-01 &middot; Live on free tiers (Vercel, Render, Neon)</sub></p>

---

## Contents

- [What changed for the PayPal AI Hackathon](#what-changed-for-the-paypal-ai-hackathon)
- [About](#about)
- [Try it live](#try-it-live)
- [Features](#features)
- [Why it exists](#why-it-exists)
- [How it works](#how-it-works)
- [Engineering quality](#engineering-quality)
- [Run it locally](#run-it-locally)
- [Environment variables](#environment-variables)
- [Deployment](#deployment)
- [Status and roadmap](#status-and-roadmap)
- [Credits](#credits)

## What changed for the PayPal AI Hackathon

This project began before the hackathon period as a rules-based risk-scoring app, built with a collaborator who wrote its original frontend. At the start of the period (2026-10-01) the backend had no PayPal code. Everything below was built and merged between 2026-10-21 and 2026-11-09 by one person; each row links to its pull requests. The PayPal sandbox is used throughout, so no real money moves. Agent payments use a simulated PayPal client (an agent cannot click through PayPal's approval window); the decision path is the real one.

| Area | What was added | Pull requests |
|---|---|---|
| PayPal | Orders create, authorize, capture, void and refund behind the risk gate; hold expiry and partial refunds; idempotency keys; a signature-verified webhook receiver | [#33](../../pull/33), [#44](../../pull/44), [#45](../../pull/45), [#42](../../pull/42), [#81](../../pull/81) |
| AI analyst | Bounded verdict that can escalate but never release; evidence timeline; token bucket, circuit breaker and retry; ask the analyst; case narrative; a grounding check on every AI text | [#35](../../pull/35), [#40](../../pull/40), [#43](../../pull/43), [#74](../../pull/74), [#79](../../pull/79), [#87](../../pull/87), [#90](../../pull/90) |
| Scoring and feedback | Explainable second score; editable rules; reviewer decisions as labels; per-rule false alarms; agent-drafted rule changes replayed over stored payments | [#30](../../pull/30), [#32](../../pull/32), [#49](../../pull/49), [#80](../../pull/80), [#64](../../pull/64) |
| Agentic commerce | Agent mandates (merchant, per-payment cap, total cap, expiry, revoke), agent context on a case, owner notices, a demo agent persona | [#86](../../pull/86), [#89](../../pull/89), [#91](../../pull/91) |
| Review and roles | Review queue and limits; analyst, reviewer and admin roles; four-eyes approval for over-limit decisions and refunds; customer status and note | [#36](../../pull/36), [#37](../../pull/37), [#46](../../pull/46), [#47](../../pull/47), [#88](../../pull/88) |
| Reading a case | Account and device ring graph; similar past cases with pgvector | [#73](../../pull/73), [#82](../../pull/82) |
| Operations | Rate limits, deep health, JSON logs, indexes and keyset pages, incident digest, a load test with measured numbers | [#38](../../pull/38), [#66](../../pull/66), [#70](../../pull/70), [#71](../../pull/71), [#72](../../pull/72) |
| Product and UX | A public tour with live counts and one-click sandbox sign-in, a guided path through the demo for each role, a redesigned case card (signal cards, tabbed investigation, decision bar), and a design pass over the whole app | [#99](../../pull/99), [#100](../../pull/100), [#101](../../pull/101), [#102](../../pull/102), [#103](../../pull/103), [#104](../../pull/104) |
| AI resilience | Fallback Gemini models when one is out of quota or busy, a 20 s wait for reviewer-started calls, the analyst's read of held demo cases, no rate on the Feedback page below 5 decisions | [#106](../../pull/106), [#107](../../pull/107), [#108](../../pull/108) |

Measured, with the source page for each: on 40 held-out cases the AI analyst agrees with the label in 34 against 29 for the rules alone, with overlapping intervals (71 to 93% and 57 to 84%), so a likely gain and not a proven one ([docs/ai-evaluation.md](docs/ai-evaluation.md)); a verdict took 1.0 s at the median and would cost $0.0006 at the paid price, over 12 traced calls ([docs/analyst-tracing.md](docs/analyst-tracing.md)); the grounding check accepted 10 of 10 faithful texts and rejected 12 of 12 planted fabrications in its synthetic corpus ([docs/analyst-grounding.md](docs/analyst-grounding.md)); list and staff pages stay flat to 40 requests a second at 0.5 CPU with no server errors ([docs/performance.md](docs/performance.md)). Not claimed: a live rejection rate for the AI, an accuracy gain from similar cases (equal to the baseline on 9 cases), or any figure from the demo reviewer decisions, which are scripted.

To try it: open the [tour](https://fintech-fraud-detection-aryan.vercel.app/tour) and sign in as the customer, reviewer or admin with one click; a guide bar then walks each role through the app page by page. As Admin, open Agents for four mandates and Review Queue for a payment an agent made from an unused device. `bin/rails demo:traffic` seeds that data locally and `bin/rails demo:clean` removes it.

---

## About

Sentrix sits between PayPal's authorize and capture. When a buyer approves a payment in PayPal's window,
PayPal holds the money and nothing is taken yet; Sentrix judges the payment in that window and then tells
PayPal to capture it or void it.

Each payment goes through six steps, all on record:

1. **PayPal checkout.** The buyer approves in PayPal's own window (sandbox). PayPal authorizes; nothing is captured.
2. **Risk rules.** The amount against the buyer's usual spend, payment speed and a new or missing device add up a
   score. An admin edits the rules; 70 or more blocks, 30 or more holds.
3. **Model score.** A small logistic regression gives a second score with its top reasons. It can ask for a hold,
   never a block.
4. **AI analyst.** Gemini reads a facts-only summary (bands, flags, rule names; no ids, emails, IPs or device ids)
   and returns approve, review or block with an explanation. It can escalate a payment to a person but never void
   or release one, and every text it writes is checked against the facts before it is shown.
5. **Human gate.** A reviewer sees the three signals side by side and decides within a limit; above it, or for a
   refund, an admin settles it.
6. **Capture or void.** Sentrix calls PayPal. Idempotency keys make a repeated click safe.

Around that core: shopping agents that pay only inside a written mandate, reviewer decisions that become labels,
rule changes an agent drafts and replays over stored payments, and a customer who is told why a payment is held
and can answer.

The project started as a rules-only risk-scoring app (still the base of steps 2 and the baseline below); see
[What changed for the PayPal AI Hackathon](#what-changed-for-the-paypal-ai-hackathon) for what was added since.

## Try it live

Open **https://fintech-fraud-detection-aryan.vercel.app/tour** and pick a role, or sign in on the sign-in page:

| Role | Email | Password |
|---|---|---|
| Customer | `john@example.com` | `password123` |
| Reviewer (approves held payments up to $5,000) | `judge.reviewer@sentrix.demo` | `password123` |
| Admin (settles requests above a reviewer's limit and refunds, manages users) | `judge.admin@sentrix.demo` | `password123` |

These are public sandbox accounts (PayPal sandbox, no real money); the sign-in page lists them too. They are read-only
(name and password cannot be changed), and the sandbox admin cannot change other admins or these accounts, or make
anyone an admin; `rake demo:judges` creates and resets all three. The API runs on a free instance that sleeps after 15
minutes without traffic, so the first sign-in can take about a minute.

Things to try in the first two minutes (the guide bar at the top of each page follows the same path):

1. As the **reviewer**, open **Review Queue**. Each card is a payment PayPal has authorized but not captured: why it
   was held, the rules score, the model score and the AI analyst's verdict side by side.
2. Ask the analyst **Why this verdict?**, then open the **Similar cases**, **Case narrative** and **Linked accounts**
   tabs. The answer is checked against the case facts before it is shown and never changes the decision.
3. **Capture at PayPal** or **Void at PayPal**: a real call to PayPal's sandbox, written to the audit log.
4. As the **admin**, open **Agents** for the agent mandates and **Rule Changes** for an agent-drafted rule change with
   its replay over stored payments.
5. As the **customer**, pay with PayPal's sandbox buttons on **Pay**, then open **History**.

<table>
  <tr>
    <td width="50%"><img src="docs/images/sentrix-history.png" alt="Payment history with status, rules score, model score, AI verdict and action taken per payment"><p align="center"><sub>Every payment with its outcome, scores and the decision taken</sub></p></td>
    <td width="50%"><img src="docs/images/sentrix-audit.png" alt="Audit log: drafted case narratives and a capture, each with who did it and the state before and after"><p align="center"><sub>The audit log: who decided, what PayPal was told</sub></p></td>
  </tr>
</table>

## Features

**Payments and decisions**

- **PayPal Orders v2 (sandbox)**: create, authorize, capture, void and refund behind the risk gate; hold expiry,
  partial refunds, idempotency keys and a signature-verified webhook receiver with event-id dedupe
  ([docs/paypal-webhooks.md](docs/paypal-webhooks.md)).
- **AI analyst** on Gemini: a bounded verdict, "Why this verdict?" and "What would change it?" answers, and a
  drafted case narrative saved to the audit trail. A grounding check replaces any text that names a number, rule or
  identifier not in the facts. Behind a token bucket, a circuit breaker, one retry and fallback models; the payment
  verdict waits at most 8 s, a reviewer's question 20 s, and a failure falls back to rules only
  ([docs/analyst-resilience.md](docs/analyst-resilience.md), [docs/ask-analyst.md](docs/ask-analyst.md)). Every call is
  an OpenTelemetry trace with its steps, time, tokens and errors, and never the case facts
  ([docs/analyst-tracing.md](docs/analyst-tracing.md)).
- **Review queue and roles**: a case card per held payment (signal cards, tabs for asking the analyst, similar cases,
  the narrative and linked accounts, a decision bar); analyst, reviewer and admin roles with decision limits;
  four-eyes approval above a limit and for refunds.
- **Similar cases** with pgvector (nearest decided payments and what a person did) and **linked accounts** that
  share a device.
- **Customer side**: a held payment says in plain words what is happening, and the customer can send the reviewer
  one note (never sent to the AI).

**Agents and feedback**

- **Agent mandates**: a customer gives a shopping agent one merchant, a cap per payment, a cap in total and an end
  date, revocable at any time. The agent's token is stored only as a digest; a payment outside the mandate is
  refused and audited, and one inside it is still judged by the rules, the model and the analyst. Agent payments use
  a simulated PayPal client ([docs/agent-mandates.md](docs/agent-mandates.md)).
- **Reviewer decisions as labels**: the Feedback page scores the rules, the model and the analyst against them and
  lists each rule's false alarms; below 5 answered decisions it says "Too few to score"
  ([docs/feedback-loop.md](docs/feedback-loop.md)).
- **Rule changes with a replay**: when people keep overriding a rule, an agent drafts one change and replays it over
  every stored payment (false alarms, misses, held counts before and after). Only an admin accepting it changes
  the live rule.

<table>
  <tr>
    <td width="50%"><img src="docs/images/sentrix-agents.png" alt="Agent mandates: merchant, caps, end date and status for each agent"><p align="center"><sub>Agent mandates with caps, end dates and revocation</sub></p></td>
    <td width="50%"><img src="docs/images/sentrix-rule-change.png" alt="An agent-drafted rule change with its replay over stored payments, waiting for an admin"><p align="center"><sub>A drafted rule change, replayed over stored payments</sub></p></td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/images/sentrix-narrative.png" alt="A case narrative drafted by the AI analyst on the case card"><p align="center"><sub>A case narrative drafted by the analyst</sub></p></td>
    <td width="50%"><img src="docs/images/sentrix-feedback.png" alt="Feedback page: rules, model and analyst scored against reviewer decisions"><p align="center"><sub>Rules, model and analyst scored against reviewer decisions</sub></p></td>
  </tr>
</table>

**The base app (before the hackathon)**

- **Rule-based risk scoring** on every new transaction, synchronous: the API answers with the
  outcome, the score and the rules that fired (see [the rules](#the-rules)).
- **Explainable second score**: a small logistic regression runs next to the rules, returns a risk
  estimate and the three strongest reasons, and can raise a flag but never blocks (see
  [the second score](#the-second-score)).
- **Per-customer baseline**: transaction count, total and average amount, updated only from approved
  payments, so a fraudster's blocked attempts never move the average. The first device used for an
  approved payment becomes the trusted device.
- **Device tracking**: payments from another device, or with no device id, add risk.
- **Customer feedback** on each verdict (accurate or not, with a comment), once per transaction,
  recorded in the audit log.
- **Notifications** for every flagged or blocked payment (list, mark read, mark all read, delete) and
  an **email** on every block, sent in the background by Solid Queue.
- **Audit log** of every decision and every piece of feedback, and of every role or status change an admin makes.
- **Admin API** (`/api/v1/admin`): admins and managers list users with filters and pagination; admins suspend or reactivate an account and change a role, each change written to the audit log, and read the audit log itself. Admins also tune the risk rules (thresholds, points, multipliers) with an audited change and a reset to defaults; managers can read them. A suspended user's open session ends on its next request.
- **Weekly report** job (`WeeklyReportJob`) that emails each customer a summary of their last 7 days.
- **API reference** at [`/api-docs/`](https://fintech-fraud-detection-aryan.vercel.app/api-docs/): all 66 operations in
  Swagger UI, with try-it-out against the demo. Each request the integration tests make is checked against the same
  file, and CI fails when an answer differs from it or when a documented request or success answer has no test:

  <img src="docs/images/sentrix-api-docs.png" width="90%" alt="The API reference: how to sign in, the answer format, retries and limits, then the payment operations">

- **Analytics API and dashboard**: totals by outcome, volume over 7, 30 or 90 days, risk distribution,
  a day-by-hour heatmap, score ranges, top triggered rules and high-risk payments, filterable by
  period, status and payment method.
- **Transactions view** with search, filters, sorting and CSV or PDF export.
- **Accounts**: sign-up, sign-in and sign-out with a server-side session cookie; light and dark themes.

## Why it exists

A learning project: the two of us built it to learn rule-based risk scoring and background jobs in
Rails 8 on a realistic fintech problem. It taught how to keep scoring explainable (each blocked or
flagged payment lists the rules that fired), how to keep a decision and its side effects consistent,
and how much a small app has to handle once sessions, devices and audit logs are real.

## How it works

```mermaid
flowchart LR
    B["Browser<br/>React SPA"] --> V
    subgraph Vercel["Vercel (free)"]
        V["Static frontend<br/>rewrites /api/* to Render"]
    end
    V -- "/api/*, first-party cookie" --> R
    subgraph Render["Render (free, Singapore)"]
        R["Rails 8.1 API (Puma)<br/>+ Solid Queue in the same process"]
    end
    R --> N[("PostgreSQL<br/>Neon, Singapore")]
```

What happens when a payment is created (`POST /api/v1/transactions`):

```mermaid
sequenceDiagram
    actor C as Customer
    participant API as TransactionsController
    participant E as TransactionRiskEvaluator
    participant R as RiskRulesProcessor
    participant P as TransactionPostProcessor
    participant Q as Solid Queue
    C->>API: amount, payment method, device id
    API->>E: evaluate (one database transaction)
    E->>R: transaction + customer baseline
    R-->>E: score, rules fired, outcome
    E->>P: save evaluation, set status, notify, audit log
    P->>P: approved? update the baseline, trust the first device
    P-->>Q: blocked? enqueue the alert email
    API-->>C: 201 with outcome, score and rules
```

The rules, the evaluation record, the status change, the notification and the audit entry all run
inside one database transaction: if any step fails, none of them is saved. Only the email leaves the
transaction, as a background job.

### The rules

| Rule | Fires when | Points |
|---|---|---|
| `FIRST_TRANSACTION_HIGH_AMOUNT` | the customer's first payment is over 100,000 | 30 |
| `AMOUNT_DEVIATION_HIGH` / `_MEDIUM` / `_LOW` | the amount is at least 10x / 5x / 2x the customer's average | 40 / 30 / 20 |
| `RAPID_MEDIUM_AMOUNT` | 1,000 to 9,999, with 4 or more payments in the last minute | 20 |
| `RAPID_LARGE_AMOUNT` | 10,000 to 49,999, with 3 or more in the last minute | 30 |
| `RAPID_VERY_LARGE_AMOUNT` | 50,000 or more, with 2 or more in the last minute | 40 |
| `UNTRUSTED_DEVICE` | the device differs from the customer's trusted device | 30 |
| `MISSING_DEVICE_ID` | no device id was sent | 50 |

Outcome: under 30 approved, 30 to 69 **flagged**, 70 or more **blocked**. These numbers are the shipped
defaults. Nineteen of them (thresholds, points, multipliers, amount bounds, the velocity window) live in the
`risk_rule_settings` table and an admin can change them through the API without a deploy; see
[`RiskRuleConfig`](backend/app/models/risk_rule_config.rb) for each key, its default and its allowed range.

### The second score

The rules are fixed constants, so they cannot see the hour, the payment method, a new IP address or
a burst over the last hour. A logistic regression adds those signals as a second opinion:

- **What it returns**: `ml_score` (a probability) and `ml_explanation` (the top three features that
  pushed it up, each with its contribution) on every transaction. The contributions are exact for a
  linear model: coefficient times the feature's distance from the training average.
- **What it can do**: lift an approved payment to flagged, with the rule `ML_RISK_SCORE`. It never
  blocks, never lowers a rule result, and if it fails the rules decide alone. `ML_SCORE_ENABLED=false`
  turns it off.
- **How it is served**: a versioned file of coefficients ([`risk_model_v1.json`](backend/config/ml/risk_model_v1.json))
  evaluated in plain Ruby ([`ml_risk_scorer.rb`](backend/app/services/ml_risk_scorer.rb)). No extra gem, no
  extra service, no cost, no cold start.
- **How it was built**: [`ml/`](ml/) holds the synthetic data generator, the training script and the
  results. Training ran on Kaggle, not on a laptop. A golden test replays vectors from the training run in Ruby, so
  the two implementations cannot drift apart unnoticed.

**Measured on 40,000 held-out synthetic transactions (3.4% fraud), 2026-10-21**

| | Precision | Recall | False positive rate | PR-AUC |
|---|---|---|---|---|
| Rules alone (flagged or blocked) | 5.5% | 18.3% | 11.0% | 0.045 |
| Rules or logistic regression (shipped) | 7.7% | 31.4% | 13.1% | 0.112 (model alone) |
| Rules or gradient boosting | 7.8% | 31.7% | 13.0% | 0.127 (model alone) |
| Rules or isolation forest | 6.0% | 23.8% | 13.0% | 0.071 (model alone) |

The cut-off was chosen on a separate validation set so the second score adds at most two points of
false positives. Gradient boosting is 0.3 points better on recall, not enough to give up exact
explanations and a dependency-free scorer, so logistic regression ships. Full numbers:
[`ml/results/metrics.json`](ml/results/metrics.json) and [`docs/ml-second-score.md`](docs/ml-second-score.md).

**Limit, stated plainly:** there is no real labelled fraud data. The labels come from a generator I
wrote ([`ml/synthetic.py`](ml/synthetic.py)), so these numbers show the second score adds signal the
rules lack on that generator, not that it detects real fraud. The customer feedback (accurate or not)
already stored on each evaluation is the route to real labels.

Reviewer decisions are now stored as labels too, and `rake ml:export` plus `ml/retrain.py` retrain on them and
compare with the shipped model on a fixed hold-out; the procedure and the result are in
[`docs/ml-retrain.md`](docs/ml-retrain.md).

### Tech stack

| Layer | Technology |
|---|---|
| Backend | Ruby on Rails 8.1 (API mode), Ruby 3.2, Puma, Solid Queue (database-backed jobs, no Redis), Action Mailer |
| Database | PostgreSQL: 16 locally in Docker, Neon (free) in production |
| Frontend | React 19, TypeScript, Vite 7, Tailwind CSS 3, Redux Toolkit, TanStack Query, Axios |
| Tests and checks | Minitest, Vitest, Brakeman, bundler-audit, RuboCop, ESLint, Prettier |
| Hosting | Vercel (frontend), Render free web service (API, Docker), Neon free (PostgreSQL) |
| Local setup | Docker Compose for the API and PostgreSQL; mise pins Node for the frontend |

### Design decisions

1. **Additive, explainable rules instead of a model.** Every decision is a sum of named rules, so the
   response, the audit log and the dashboard can all say why. Trade-off: fixed thresholds that do not
   adapt beyond the customer's averages.
2. **Score synchronously, in one database transaction.** The customer gets the verdict in the same
   response, and a decision is never half-saved. Trade-off: every rule adds latency to the payment
   request; slow work (email) is pushed to a job.
3. **The baseline learns only from approved payments.** Blocked or flagged attempts never raise the
   average that later payments are compared with. Trade-off: a new customer has no average, so only
   the first-payment and device rules protect their first payments.
4. **Solid Queue inside Puma.** Jobs live in PostgreSQL and run in the web process, so one free
   instance runs everything without Redis. Trade-off: jobs share the instance's 512 MB and CPU with
   web requests.
5. **The frontend proxies `/api` to the API.** Vercel rewrites `/api/*` to Render, so the session
   cookie is first-party and works in browsers that block third-party cookies. Trade-off: one extra
   hop per request.

<details>
<summary><strong>Project structure</strong></summary>

```
compose.yaml                     local API + PostgreSQL
render.yaml                      Render blueprint for the API
backend/                         Rails API
  app/controllers/api/v1/        auth, transactions, feedback, notifications, analytics, health, admin
  app/services/                  risk_rules_processor, transaction_risk_evaluator,
                                 transaction_post_processor
  app/models/                    user, transaction, device, fraud_evaluation,
                                 user_transaction_stat, notification, audit_log
  app/jobs/, app/mailers/        weekly report job, blocked-payment and weekly emails
  config/recurring.yml           Solid Queue schedule
  test/                          models, services, integration, mailers
  postman/, public/openapi.yaml  API documentation
frontend/                        React + TypeScript (Vite)
  src/pages/                     dashboard, transactions, risk analysis, settings, help
  src/features/                  auth, dashboard, transactions, notifications
  src/store/, src/hooks/         Redux Toolkit store, TanStack Query hooks
```

API documentation: the [API reference](https://fintech-fraud-detection-aryan.vercel.app/api-docs/), its
[OpenAPI file](backend/public/openapi.yaml) and the
[Postman collection](backend/postman/MASTER_COLLECTION.json).

</details>

## Engineering quality

| Area | What is in place |
|---|---|
| Tests | Backend: 526 Minitest runs (2,252 assertions, 2027-01-01) over models, the risk evaluator, integration tests of auth, transactions, notifications, analytics, the admin API and the editable rules, and mailers. Frontend: 174 Vitest tests in 23 files (UI components, hooks, Redux slices, form schemas, utils), all passing on 2026-10-15 |
| Security | Session in an httpOnly, Secure, SameSite=None cookie; CORS and Rails host authorization limited to the frontend origin; `SECRET_KEY_BASE` from the environment, never committed; secrets only in `.example` files |
| Consistency | Each decision and its side effects are written in one database transaction |
| CI | GitHub Actions on every push and pull request: Minitest against PostgreSQL 16, Vitest, the TypeScript check and the production build (`.github/workflows/ci.yml`); CodeQL for Ruby, TypeScript and the workflows; Dependabot version updates, grouped weekly |
| Checks available, not in CI yet | Brakeman, bundler-audit and RuboCop (backend); ESLint and Prettier (frontend). They report existing findings, fixed in the next iteration before they become required |
| Measured | Production image under a 512 MB limit: about 210 MB in use, healthy in 9 s (2026-10-14) |

Run them:

```bash
docker compose exec api bin/rails test          # backend tests (API container running)
docker compose exec api bundle exec brakeman    # security scan
cd frontend && npm test                         # frontend tests
cd frontend && npm run lint                     # ESLint
```

## Run it locally

Works on Windows (Git Bash), macOS and Linux. You need **Docker** (Docker Desktop on Windows and
macOS, started first) and **Node 24**. Ruby and PostgreSQL are not installed on the host: they run in
containers.

### 1. API and database (Docker Compose)

From the repository root:

```bash
docker compose up
```

The first run installs the gems, creates, migrates and seeds the database, and takes a few minutes.
It is ready when this returns `"status":"ok"`:

```bash
curl http://localhost:3000/api/v1/health
```

The deep check (database, job queue, AI analyst) is `/api/v1/health/deep`; logs, request ids and the warm-up ping are in
[`docs/health-and-logs.md`](docs/health-and-logs.md).

The API is at `http://localhost:3000/api/v1`. Stop it with `docker compose down` (add `-v` to also
drop the database and the gem cache).

### 2. Frontend (Vite)

Node is pinned in `frontend/mise.toml`. With [mise](https://mise.jdx.dev) installed, it picks Node 24
for you; otherwise use any Node 24.

```bash
cd frontend
cp .env.example .env      # points the app at the local API
mise install              # skip if you manage Node another way
npm ci
npm run dev
```

Open `http://localhost:5173` and sign in with a seeded demo user: `john@example.com` /
`password123`. Then try the payments from [Try it live](#try-it-live).

<details>
<summary><strong>Without Docker</strong></summary>

Install Ruby 3.2 and PostgreSQL yourself, copy `backend/.env.development.example` to `backend/.env`
and fill in your database user, then from `backend/`: `bundle install`, `bin/rails db:prepare`,
`bin/rails server`.

</details>

## Environment variables

Local runs need nothing beyond the defaults above: `compose.yaml` sets the backend variables and
`frontend/.env.example` the frontend ones.

**Frontend** (`frontend/.env`)

| Variable | What it is | Local value |
|---|---|---|
| `VITE_API_BASE_URL` | Base URL of the backend API (`/api/v1` on Vercel) | `http://localhost:3000/api/v1` |
| `VITE_APP_NAME` | Name shown in the UI | `Fintech Risk Engine` |
| `VITE_PAYPAL_CLIENT_ID` | PayPal sandbox client id for the checkout buttons on Pay | optional |

**Backend** (see `backend/.env.development.example` and `backend/.env.production.example`)

| Variable | What it is | Needed |
|---|---|---|
| `DATABASE_HOST`, `DATABASE_PORT`, `DATABASE_USER`, `DATABASE_PASSWORD`, `DATABASE_NAME` | PostgreSQL connection for development | local |
| `DATABASE_URL` | PostgreSQL connection string | production |
| `SECRET_KEY_BASE` | Signs the session cookie (`bin/rails secret`) | production |
| `FRONTEND_URL` | Frontend origin: allowed by CORS and by host authorization (it proxies `/api`) | always |
| `APP_HOST` | The API's own host: host authorization and links in emails | always |
| `ML_SCORE_ENABLED` | `false` switches the second score off; default on | optional |
| `PAYPAL_CLIENT_ID`, `PAYPAL_CLIENT_SECRET`, `PAYPAL_BASE_URL` | PayPal REST app (sandbox) for orders, capture, void and refund | for PayPal |
| `PAYPAL_WEBHOOK_ID` | Webhook id used to verify PayPal's signature on incoming events | for webhooks |
| `GEMINI_API_KEY` | Gemini API key; without it the analyst is off and the rules decide alone | for the analyst |
| `GEMINI_MODEL`, `GEMINI_FALLBACK_MODELS` | Main model (default `gemini-3.1-flash-lite`) and a comma-separated list tried in order when a model refuses | optional |
| `AI_ANALYST_ENABLED` | `false` switches the analyst off | optional |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | Sends the analyst's traces to an OpenTelemetry backend; without it they go to the JSON log only | optional |
| `SOLID_QUEUE_IN_PUMA` | `true` runs background jobs inside the web process | optional |
| `SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD` | Mail server for the emails; without `SMTP_USERNAME` mail is skipped | optional |
| `RAILS_LOG_LEVEL` | Log level | optional |

Never commit a real `.env` file; only the `.example` files are tracked.

## Deployment

Free tiers only: the API on a Render free web service (Docker), PostgreSQL on Neon, the frontend on
Vercel. Pushes to `main` deploy the frontend automatically; Render rebuilds the API when `backend/`
changes.

<details>
<summary><strong>Backend on Render</strong></summary>

1. Neon: create a project, open *Connect*, turn connection pooling off and copy the direct connection
   string (migrations take advisory locks, which a pooler breaks).
2. Render: *New > Blueprint*, pick this repository. `render.yaml` creates the free web service from
   `backend/Dockerfile`, generates `SECRET_KEY_BASE`, and asks for `DATABASE_URL`, `FRONTEND_URL` and
   `APP_HOST`.
3. The container runs `bin/rails db:prepare` on every start, then Puma on `$PORT` with Solid Queue
   inside it. Health check: `/up`.
4. Demo data: on an empty database `db:prepare` loads the schema and runs `db/seeds.rb` once (5 users,
   32 transactions); later restarts only migrate.

</details>

<details>
<summary><strong>Frontend on Vercel</strong></summary>

1. Import the repository with root directory `frontend` (framework preset: Vite).
2. Set `VITE_API_BASE_URL=/api/v1`. If the Render service URL differs from the one in
   `frontend/vercel.json`, update the rewrite destination.
3. Put the Vercel URL in the API's `FRONTEND_URL`.

</details>

## Status and roadmap

**Reached:** runs locally from a fresh clone on Windows and Linux (checked 2026-10-13) and is live on
free tiers since 2026-10-15. Checked live that day: sign-in, session cookie, transaction list, and a
95,000 payment from a new device blocked.

**Known limitations**

- The free API instance sleeps after 15 minutes idle; the first request after that takes about a
  minute.
- The live demo sends no email (no mail server is configured), so block alerts and weekly reports
  appear only as in-app notifications and audit entries.
- Agent payments use a simulated PayPal client: an agent cannot click through PayPal's approval window.
- The demo reviewer decisions are scripted, so the Feedback page figures are not real-world rates.
- The PayPal webhook receiver is tested, but production has not yet recorded a signed live delivery.
- The AI analyst can be talked out of a hold by text planted in its facts: in a benchmark the live prompt held 34 of 80 times.
  No text a customer writes reaches it today and its verdict cannot release a payment ([docs/ai-evaluation.md](docs/ai-evaluation.md#planted-instructions)).
- The live demo runs the benchmarked model, `gemini-3.1-flash-lite`, since 2027-01-01. When it is out of quota the demo falls back to
  `gemini-3.5-flash-lite`, which scored 31 of 40 against 34 and changed its answer between runs in 8 cases of 40.
- The Gemini free tier has a small daily quota per model; when every model refuses, the analyst falls back to the
  rules-only text and says so.
- CI runs the tests and the build only; lint, Brakeman and bundler-audit join once their existing findings are fixed.
- The API reference page keeps Swagger UI's own look, with its low-contrast version labels and nested buttons (axe,
  2027-01-01).
- Ruby 3.2 is past end of life, and `bundler-audit` reports advisories in the locked gems.

**Planned**

- [x] CI (GitHub Actions) running both test suites and the build on every push, CodeQL and Dependabot
- [ ] Lint and the security checks (Brakeman, bundler-audit, `npm audit`) required in CI
- [ ] An uptime check on the live URL and Lighthouse numbers for the frontend
- [ ] Ruby and gem upgrades until Brakeman and bundler-audit are clean
- [ ] Period-over-period change on the dashboard cards, computed by the analytics API
- [x] Explainable second risk score next to the rules (2026-10-21)
- [x] Admin API for the users and audit-log pages (2026-10-22)
- [x] Risk rules editable by an admin, audited, with defaults and limits (2026-10-22)
- [x] Held-out benchmark of the AI analyst with planted instructions (2026-12-31)
- [x] Traces of every AI analyst call (2026-12-31)
- [x] API reference for every endpoint, checked by the tests (2027-01-01)
- [ ] Confirm the weekly report schedule (`config/recurring.yml`) runs in production

## Credits

Built by two people:

- **Aryan Deshmukh** ([A-RYAN-1](https://github.com/A-RYAN-1)): the backend (Rails API, risk rules
  engine, PostgreSQL, Solid Queue jobs) and this free deployment.
- **Tanmay Tambat** ([OldStager01](https://github.com/OldStager01)): the frontend and the original deployment. The
  original repository is
  [OldStager01/fintech-fraud-detection](https://github.com/OldStager01/fintech-fraud-detection).

## License

Released under the [MIT License](LICENSE). Copyright (c) 2026 Aryan Deshmukh and contributors.
