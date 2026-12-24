# Contributing to Qaillo

Thank you for your interest in contributing to **Qaillo**.

## Development Guidelines
1. **Preserve Architecture:** Keep business logic in `with sharing` Apex services (`WITH USER_MODE`, `Security.stripInaccessible`), mutations in `Qaillo_*` Autolaunched Flows with Fault paths and `isConfirmed` confirmation gates, and conversational routing in `Qaillo.agent`.
2. **No Hardcoded Secrets or Org IDs:** Never commit Salesforce authentication files (`.sf/`, `.sfdx/`), credentials, tokens, org IDs, or usernames.
3. **Test Coverage:** All Apex changes must include positive, negative, bulk, and `System.runAs()` security tests and maintain >=75% coverage with zero warnings.
4. **Pull Requests:**
   - Fork the repository and create a feature branch from `main`.
   - Run `sf project deploy validate --test-level RunSpecifiedTests` against your target Developer/Scratch org before opening a PR.
   - Document any metadata or configuration changes in `CHANGELOG.md`.
