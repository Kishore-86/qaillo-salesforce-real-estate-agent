# Qaillo v1.0.0 — GitHub Repository Preparation & Hygiene Report

**Status:** **READY** (Pending owner license selection & explicit Git/GitHub approval)

---

## 1. Security & Hygiene Audit
- **Credentials, Tokens, Keys, PII:** Scanned `force-app/main/default/classes/`, `lwc/`, and `docs/` — **zero** exposed passwords, access tokens, private keys, or real customer PII. All sample emails use reserved `example.com`.
- **`.gitignore` Verification:** Properly excludes `.sf/`, `.sfdx/`, `.localdevserver/`, `node_modules/`, `coverage/`, `*.log`, `.env`, `.pmdCache`, `.eslintcache`.
- **Org-Specific Value:** `default_agent_user` in `Qaillo.agent` (`case_support_agent@00dg5000001dayg1611846316.ext`) is documented in `README.md` and `docs/installation-guide.md` to update per target org.

---

## 2. Recommended GitHub Metadata (For Owner Approval)
- **Recommended License:** **MIT License** (simple, permissive, standard for open-source Salesforce DX reference projects) or **Apache-2.0** (adds explicit patent grant). *Do not add `LICENSE` until owner selects and approves.*
- **Repository Description:**  
  `Salesforce-native AI Real Estate Intelligence Agent built with Agentforce, Apex, Flow, LWC, and Salesforce DX (API v68.0).`
- **Recommended Topics:**  
  `salesforce`, `agentforce`, `salesforce-dx`, `apex`, `lightning-web-components`, `salesforce-flow`, `real-estate`, `ai-agent`
- **Release Tag:** `v1.0.0` (only after owner approves publication).

---

## 3. Contribution & Security Reporting Guidance
- **Contributions:** Follow [project-development-rules.md](project-development-rules.md) — inspect existing code, preserve `with sharing` / `WITH USER_MODE` / CRUD/FLS checks, include `@IsTest` + `sfdx-lwc-jest` tests, and validate via `sf project deploy validate` before submitting a PR.
- **Security Reporting:** Report suspected security issues (e.g., FLS/sharing bypasses or confirmation-gate gaps) privately to the repository maintainer rather than opening a public issue.
