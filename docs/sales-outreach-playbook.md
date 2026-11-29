# Freelance Sales, Cold Outreach & Cold Calling Playbook

This workflow treats **personal freelance acquisition** with the same calm, repeatable engineering discipline as shipping code—inside a **private T3 Code workspace** (`~/Projects/freelance-ops`).

## 1. Setting Up Your Private Workspace (2 Minutes)
Keep all real leads, email addresses, phone numbers, and client notes **outside** the public `workflow` repo:

```bash
cp -r ~/Projects/workflow/templates/freelance-ops ~/Projects/freelance-ops
cd ~/Projects/freelance-ops
mv crm/leads.template.csv crm/leads.csv
mv crm/pipeline.template.md crm/pipeline.md
mv offers/case-studies.template.md offers/case-studies.md
```

Fill in your positioning, pricing floor, booking link, and real proof points inside `~/Projects/freelance-ops/AGENTS.md` and `offers/case-studies.md`.

## 2. Daily Outreach Loop in T3 Code

| Step | Skill / Tool | Time | Output |
| :--- | :--- | :---: | :--- |
| **1. Qualify & Research** | `prospect-research` | 10 min | Audits 5–10 prospect URLs and extracts 1 verifiable UX/speed/conversion signal per lead. |
| **2. Draft Outreach** | `cold-outreach` | 10 min | Generates <100-word personalized emails + 2 follow-ups + cold-call cards (permission opener, reason, bridge question, objection pivots). |
| **3. Update Pipeline** | `crm/leads.csv` & `crm/pipeline.md` | 5 min | Logs touch dates, status, and exact next follow-up date. |
| **4. Prep Calls** | `call-prep` | 5 min | 1-page pre-call brief before discovery; post-call recap email + 2-tier proposal right after. |
| **5. Stay Consistent** | T3 Code `/schedule` | Automated | Weekday morning reminder to clear overdue follow-ups and prep scheduled calls. |

## 3. Rules That Keep Reply Rates High
- **Lead with a real observation, not your resume:** *"Noticed your mobile quote button sits below 3 full scrolls on iPhone"* beats *"I am a passionate Next.js developer with 5 years of experience."*
- **Make the CTA tiny:** Ask for permission to send a 60-second Loom or have a 10-minute chat—never pitch a $5,000 redesign in Email 1.
- **Cold calling mindset:** Sound calm and unhurried. Use a 10-second permission opener, tie immediately to the concrete thing you saw on their site, and listen 70% of the time.
- **Protect client privacy:** Back up `~/Projects/freelance-ops` ONLY via `./scripts/export-data.sh --extra-dir ~/Projects/freelance-ops` or `./scripts/sync-private-data.sh` to a **private** repository.
