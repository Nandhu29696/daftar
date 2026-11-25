# ADR 0003: Models through OpenRouter, Qwen3-VL for reading, Ollama for development

**Status:** Accepted, 25 Nov 2026 (D-026) · **Revisit:** after the first golden-case run (D-060)

## Context

The Reader needs an open-weight vision model that reads Arabic and English. The Planner only
words a plan (the order is computed by code), so it needs a small, cheap text model. Risk #1 in
Daftar.md is rate limits during judging, which needs a second provider behind the gateway.

## Options (per million tokens, input / output; aggregator prices, Nov 2026)

| Model | Price | Use |
|---|---|---|
| **Qwen3-VL 30B-A3B Instruct** | **$0.15 / $0.60** (OpenRouter, DeepInfra) | Reader: vision, Arabic + English |
| Qwen3-VL 32B Instruct | $0.10–0.50 / $0.42–0.90 | Fallback reader |
| Qwen3-VL 235B-A22B | ~$0.90 / $0.90 | Only if the 30B model fails the golden cases |
| Falcon-H1-Arabic | No hosted API found | Self-hosting needs a GPU; not worth it before submission |

## Decision

1. **Development:** Ollama with a small Qwen3 and Qwen-VL model, free on the laptop.
2. **Staging and judge:** OpenRouter as the gateway, with Qwen3-VL 30B-A3B Instruct for the
   Reader and the Planner's wording. OpenRouter can route the same model to more than one
   provider, which covers the second-provider fallback. Keep the model gateway in our code
   (D-031) so another provider can replace OpenRouter by changing configuration.
3. **Pin** the exact model and provider for the judge environment at `v1.0`.
4. **Falcon-H1-Arabic:** moved out of the launch plan. D-056 becomes: measure Qwen3-VL on the
   Arabic golden cases (006, 031); use PaddleOCR's Arabic model as the second reader if they fail.
   The Agent Card and slides should then name Qwen3-VL for Arabic.

## Cost per task

One task: about 3 documents read (≈1,500 input and 300 output tokens each) and one Planner call
(≈2,000 in, 1,000 out). That is ≈6,500 input and ≈1,900 output tokens:
6,500 × $0.15/M + 1,900 × $0.60/M ≈ **$0.002 per task (≈ AED 0.008)**. Measure the real figure
in Langfuse (D-064) and replace this estimate.

| Use | Per month | USD | AED |
|---|---|---|---|
| Golden cases, nightly once CI is on (40 cases) | 30 runs | ~$2.50 | ~9 |
| Your own testing and the pilot (≈2,000 tasks) | | ~$4 | ~15 |
| Judges (≈500 tasks) | | ~$1 | ~4 |

## Consequences

- `MODEL_GATEWAY_URL` points at OpenRouter's OpenAI-compatible API; `MODEL_API_KEY` is the
  OpenRouter key. Set a monthly credit limit of $20 on the key.
- Documents leave the phone only with consent, and the gateway sends no names or ID numbers in
  prompts beyond the image itself. Check the chosen provider's data-retention terms before the pilot.

Sources: [computeprices.com: Qwen3-VL 30B](https://computeprices.com/models/qwen3-vl-30b-a3b),
[pricepertoken.com: Qwen3-VL 32B](https://pricepertoken.com/pricing-page/model/qwen-qwen3-vl-32b-instruct),
[pricepertoken.com: Qwen3-VL 235B](https://pricepertoken.com/pricing-page/model/qwen-qwen3-vl-235b-a22b-thinking),
[edenai.co: Qwen3-VL Plus](https://www.edenai.co/models/qwen3-vl-plus)
