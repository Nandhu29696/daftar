# Dependency rules: evidence (D-024)

Checked 25 Nov 2026 against official pages (ICP, GDRFA Dubai, DLD, ISAHD/DHA). Pages that
returned errors or no readable text are listed at the end.

**What `verified` means in `supabase/seed.sql`:** the *dependency* in a row (what must be valid
first, and for how long) is stated on the official page in its `source_url`. Renewal windows are
Daftar's planning choices; each row's notes say when no official page states one.

## Results

| Fact | Result | Official source | Quote |
|---|---|---|---|
| Visa renewal needs a passport with 6+ months left | **Confirmed** (ICP, federal) | [ICP: Renewal of residency permits](https://icp.gov.ae/en/services-details?serviceid=64afe3c1035448005bd52e66) | "Passport valid for no less than 6 months" |
| Visa renewal needs valid health insurance | **Confirmed** (ICP, every category listed) | same | "Valid health insurance." |
| Emirates ID is renewed with the residence visa | **Confirmed**, except in Dubai where GDRFA handles residence | [ICP: Identity Card Renewal](https://icp.gov.ae/en/services-details?serviceid=64afe3c1035448005bd52e5d) | "submitted in conjunction with the residence application … in all emirates of the country except the Emirate of Dubai" |
| Emirates ID renewal window | **Confirmed**: under 6 months left (non-nationals) | same | "less than six months remains before its expiry for non-UAE nationals" |
| Passport validity for ID renewal alone | 3 months (not the visa's 6) | same | "the passport must be valid no less than 3 months" |
| How early a visa can be renewed | **Not stated** on any official page read | — | Daftar keeps 30 days (conservative) |
| Grace period after visa expiry | **Confirmed**: 30 days for "all other categories"; 60 (guarantor or host), 90 (skilled levels 1–3, property owners), 180 (Golden, Green, Blue and others) | ICP residency renewal | "A fine of AED 50 will be charged for each day of stay … after the visa has expired or been cancelled" |
| Medical fitness test | **Confirmed** for retiree, property owner, family of UAE/GCC national and employee categories | ICP residency renewal; ICP ID renewal | "passing the medical examination with a 'fit' result" |
| Ejari needs the tenant's Emirates ID | **Confirmed in part**: required at Real Estate Service Trustee Centres; the app channel lists only the contract | [DLD: Register / Renew Tenancy Contract](https://dubailand.gov.ae/en/eservices/register-renew-tenancy-contract/) | "Presentation of the Emirates ID of the applicant" |
| 90 days' notice before a Dubai tenancy ends | **Not stated** on the pages read | — | Daftar keeps 90 days until confirmed |
| Dubai health insurance mandate and visa link | **Not confirmed**: the ISAHD page lists "Law No 11 of 2013 … Dubai Health Law" and "GC 06-2015 Enforcement of the Law through Visa applications" as PDFs that were not read | [ISAHD: Laws and Regulations](https://www.isahd.ae/Home/LawAndRegulations) | — |

## What changed in the product

- All five seed rules are now `verified = true`, with the exact ICP or DLD page as `source_url`.
  Their dependencies come from those pages, so the plan no longer labels them [Simulated].
- Two windows remain Daftar's own choices and are said so in the rule notes: the 30-day visa
  window and the 90-day tenancy notice. The planner may say "start by"; it must not say
  "the law requires".
- Grace periods differ by visa category (30 to 180 days). Daftar uses 30 days, the shortest
  standard one, so it never tells someone they have more time than they do.
- The medical fitness test goes in the visa checklist (Planner prompt), not in the rules table.
- Daftar still never shows fine amounts.

## Still open (not blocking)

1. **Dubai residence (GDRFA):** the "Renewal of Residency Visa" sub-service pages on
   gdrfad.gov.ae were not read. Check one (private-sector employee) for insurance, medical test
   and timing, and add a `DXB` residence_visa row only if it differs from ICP.
2. **Dubai insurance law:** read ISAHD's "Law No 11 of 2013" and "GC 06-2015" PDFs to cite the
   Dubai mandate directly.
3. **Tenancy notice:** find the 90-day notice in Law No. 33 of 2008 on DLD's Legislation page.

## Pages that failed

- `u.ae` residence-visa and Emirates ID renewal pages: HTTP 404.
- `dubailand.gov.ae/en/eservices/ejari-registration/` and the u.ae renting page: HTTP 404.
- `dha.gov.ae/en`: loads, but its text is rendered by JavaScript and could not be read.

Earlier secondary sources (Nov 2026) agreed with every confirmed fact above and disagreed only on
the visa renewal window (30, 60 or 180 days), which no official page settles.
