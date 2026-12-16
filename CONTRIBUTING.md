# Contributing to forge

This repo holds the plan for every Forge repo (`docs/`), the Raspberry Pi setup (`infra/pi`), tools, and later forge-hub. Help is welcome: corrections, Pi setup fixes, printer profiles, ideas.

- **Start with an issue** (or comment on one) so we agree on the shape first. Commits reference it (`Refs h3ckman/forge#N`). How issues, labels and the Project work: [`docs/guides/github.md`](docs/guides/github.md).
- **Docs follow [`docs/conventions/docs.md`](docs/conventions/docs.md):** one fact in one place, decisions in `docs/decisions/`, kept-current docs say what's true now.
- **Never commit** secrets, signing identities, or personal network details (tailnet names, LAN ranges, IPs). gitleaks runs pre-commit and in CI.

## Licence and sign-off (DCO)
Code here is **MPL-2.0** (`infra/pi/klipper/printer.cfg` is GPL-3.0, from Klipper's config); docs are **CC BY 4.0** (`docs/LICENSE`). Contributions come in under the licence of the files they touch, with a **Developer Certificate of Origin** sign-off on every commit (`git commit -s`, adding `Signed-off-by: Your Name <email>`), which certifies you have the right to submit the work (https://developercertificate.org). No CLA here (D-23).

The app repos (`forge-ios`, `forge-android`) and our own slicing engine use the Forge CLA instead: [`CLA.md`](CLA.md).

The Forge name and logo aren't licensed.
