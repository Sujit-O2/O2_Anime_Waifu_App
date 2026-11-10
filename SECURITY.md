# Security & DMCA Policy

## 🔒 Supported Versions

Only the latest release branch of O2-WAIFU receives active security and stability updates.

| Version | Supported |
| :--- | :---: |
| v19.x (Current) | ✅ |
| < v19.0 | ❌ |

---

## 🛡️ Reporting a Vulnerability

We take the security and privacy of this neural companion framework very seriously. If you discover a security vulnerability or sensitive data leak:

1. **Do NOT open a public GitHub Issue.**
2. Send an email to the repository owner at `sujit@o2waifu.app` or submit a private security advisory through **GitHub Security Advisories**.
3. Include:
   - Description of the vulnerability
   - Steps to reproduce or proof-of-concept
   - Potential impact on end-user privacy or cryptographic keys

We acknowledge reports within **48 hours** and will coordinate a private fix before public disclosure.

---

## ⚖️ Copyright & DMCA Infringement Reporting

This project, its neural engine, algorithms, database schemas, and associated source code are **strictly proprietary and confidential** under international copyright law.

If you identify unauthorized copies, forks, mirrors, or stolen implementations of this software:
- Contact the owner directly at `sujit@o2waifu.app`.
- A formal **Digital Millennium Copyright Act (DMCA)** takedown notice will be submitted to the hosting platform (e.g., GitHub DMCA Takedown) for immediate repository removal.

---

## 🔐 Core Security Commitments

- **Local-First Cryptography:** User memories, chat transcripts, and personal profiles are encrypted with 256-bit AES via SQLCipher using device hardware keystores (`flutter_secure_storage`).
- **PII Redaction:** Debug and production logs automatically redact API tokens, email addresses, and personally identifiable information through `AppLogger`.
- **Zero Remote Credential Storage:** External API tokens (`GROQ_API_KEY`, `BREVO_API_KEY`) are stored in secure local hardware vaults or environment variables—never committed to source.
