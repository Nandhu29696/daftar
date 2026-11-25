# Dependency rules: evidence (D-024)

Checked 25 Nov 2026. Every source found was a secondary source (property portals, visa agents,
news guides), not an ICP, GDRFA or DLD page. So **every rule stays `verified = false`** and the app
labels it [Simulated] until someone confirms it on the official portal and records the exact URL.

| Rule in `supabase/seed.sql` | What sources agree on | Where they disagree | Value used | Confirm on |
|---|---|---|---|---|
| Residence visa needs a **passport** with 6+ months left | All sources: at least 6 months of passport validity, or renewal is blocked | — | `min_validity_days = 180` on passport | ICP smart services; GDRFA Dubai |
| Residence visa needs valid **health insurance** | All sources: mandatory for renewal; a lapsed policy must be replaced first | — | dependency kept | DHA (Dubai), DoH (Abu Dhabi) |
| **Emirates ID** follows the residence visa | Renewed together with the visa; ICP may reject a renewal that leaves out the ID | — | dependency kept | ICP |
| **Visa renewal window** | — | 30 days, 60 days and up to 6 months before expiry are all quoted | **30 days** (the narrowest, so Daftar never tells someone to apply before they can) | ICP / GDRFA |
| **Grace period** after visa expiry | 30 days for a standard employment visa is the most common figure | 30–180 days by visa category | `grace_days = 30`; amounts never shown | ICP |
| **Ejari** needs the tenant's Emirates ID | All sources list the tenant's Emirates ID; details must match the contract | — | dependency kept (Dubai only) | Dubai Land Department / Dubai REST |
| **Tenancy notice** 90 days before the end date | Widely quoted for Dubai; not confirmed in this search | — | `renew_window_days = 90` | DLD, RERA |
| Medical fitness test before visa renewal | Mandatory for applicants aged 18+ (one source) | — | not a document type; goes in the visa checklist | ICP / DHA |

Fines: sources report a flat AED 50 a day for overstaying since February 2026, and AED 20 a day
for a late Emirates ID after a 30-day grace period (capped at AED 1,000, one source only).
**Daftar never shows amounts.** It says fines may apply and points to the official channel.

## To finish D-024 (needs a person with a browser, about 30 minutes)

For each row, open the official page, check the rule, then in `supabase/seed.sql` set
`source_url` to that exact page, `verified = true` and `verified_at = now()`. A rule may not be
marked verified without its source URL; the database refuses it.

## Sources

- [propertyfinder.ae: UAE visa renewal](https://www.propertyfinder.ae/blog/uae-visa-renewal/)
- [emirates247.com: residence visa renewal guide](https://www.emirates247.com/uae-guide/uae-residence-visa-renewal-guide-documents-steps-and-fees-explained/1942?ot=ot.AMPPageLayout)
- [dembri.com: residence visa renewal 2026](https://dembri.com/guides/uae-residence-visa-renewal-guide-2026)
- [egsh.ae: residence visa renewal Dubai](https://egsh.ae/insights/residence-visa-renewal-dubai)
- [wasl.ae: Ejari registration](https://www.wasl.ae/en/blog/guide-to-ejari-registration)
- [bayut.com: register Ejari online](https://www.bayut.com/mybayut/register-ejari-online-dubai/)
- [drivenproperties.com: Ejari 2026](https://www.drivenproperties.com/blog/how-to-register-your-tenancy-contract-with-ejari-in-dubai)
- [arabiers.com: overstay fines 2026](https://www.arabiers.com/overstay-fine-in-uae)
- [msmdoc.com: overstay fines and grace period](https://msmdoc.com/uae-visa-overstay-fines)
- [familyvisa.ae: Emirates ID fine check](https://www.familyvisa.ae/articles/emirates-id-fine-check/)
