# Survey: renewing documents in the UAE (D-021)

**Goal:** 30 responses by 1 Dec. They replace every **[To validate]** in Daftar.md (problem size,
cost, willingness to pay). It takes respondents about 4 minutes and collects no names, emails or
ID numbers.

**Fastest way to publish (2 minutes):** run [create_survey_form.gs](create_survey_form.gs) at
script.google.com. It creates this exact form, a separate interview sign-up form linked from the
thank-you message, and one spreadsheet for all responses, then prints the links.

**Where to post (day 1), with a reminder on day 3:** two UAE community groups (Facebook or
WhatsApp, e.g. neighbourhood or nationality groups), LinkedIn, your workplace, and friends who
sponsor family members. Ask each respondent to forward it to one person.

---

**Form title:** Renewing your UAE documents: a 4-minute survey

**Intro text:**
> I'm building a free app that reminds UAE residents what to renew and in what order (visa,
> Emirates ID, tenancy, insurance). This survey takes 4 minutes. It is anonymous: please don't
> enter your name or any document numbers. Answers are used only to design the app.

### About you

1. **Which emirate do you live in?** *(one)*
   Abu Dhabi · Dubai · Sharjah · Ajman · Umm Al Quwain · Ras Al Khaimah · Fujairah
2. **How long have you lived in the UAE?** *(one)*
   Less than 1 year · 1–3 years · 4–10 years · More than 10 years
3. **Whose documents do you manage?** *(all that apply)*
   Only my own · My spouse's · My children's · My parents' · A domestic worker's · Employees' (HR / PRO)
4. **Who sponsors your residence visa?** *(one)*
   My employer · A family member · I sponsor myself (investor, Golden Visa, freelancer) · Prefer not to say

### Renewals

5. **In the last 2 years, which of these did you renew?** *(all that apply)*
   Residence visa · Emirates ID · Passport · Tenancy contract / Ejari · Health insurance ·
   Car registration · Driving licence · None
6. **In the last 2 years, did any of these happen to you or your family?** *(all that apply)*
   - Missed a renewal deadline
   - Paid a late fine
   - Could not renew one document because another had expired (e.g. visa blocked by passport or insurance)
   - Had a problem at the airport or a government office because a document had expired
   - Had to visit a typing centre more than once for the same renewal
   - None of these
7. **If you paid fines in the last 2 years, roughly how much in total?** *(one)*
   None · Under AED 500 · AED 500–2,000 · AED 2,000–5,000 · Over AED 5,000 · Don't know
8. **How many hours did your last visa renewal take you in total (forms, visits, waiting)?** *(one)*
   Under 2 hours · 2–5 hours · 5–10 hours · More than 10 hours · Someone else did it
9. **How do you keep track of expiry dates today?** *(all that apply)*
   Phone calendar · Notes or spreadsheet · Rely on reminders from the issuer · My employer / PRO
   tracks them · I don't track them · Other
10. **How hard is it to know what to renew first when several documents expire close together?**
    *(scale 1 = very easy, 5 = very hard)*

### The app

11. **Would you photograph your documents so an app can read the dates for you?** *(one)*
    Yes · Yes, if the photos stay on my phone · Only if I can type the dates myself instead · No
12. **Which would help you most?** *(pick up to 2)*
    - Reminders before each expiry
    - Telling me the right order to renew things
    - A checklist of documents to bring
    - Drafted messages to my landlord, insurer or HR
    - Managing my family's documents in one place
13. **For a family plan (all your family's documents, reminders and checklists), what is the most
    you would pay per month?** *(one)*
    Nothing, only if free · AED 5 · AED 10 · AED 20 · AED 30 or more
14. **Anything else about renewals that frustrates you?** *(optional, short text)*
15. **Interview sign-up:** not a question in the survey. The thank-you message links to a
    separate sign-up form, so contact details never sit next to anonymous answers.

---

## Turning answers into numbers for Daftar.md

| Daftar.md placeholder | From question | Report as |
|---|---|---|
| Problem cost: "X of 30 survey respondents" | 6 | "N of 30 missed a deadline or paid a fine in 2 years" |
| Blocked renewals | 6 (third option) | "N of 30 had one renewal blocked by another document" |
| Time spent | 8 | median hours |
| Who sponsors family | 3 | share managing someone else's documents |
| On-device reading matters | 11 | share choosing "only if the photos stay on my phone" |
| Family plan price | 13 | median of those willing to pay, and the share at each price |

Store the export in a private folder, not in this repo.
