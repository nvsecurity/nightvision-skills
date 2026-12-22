---
max_turns: 10
allowed_tools: [Read, Glob, Grep, Skill]
---

NightVision flagged a few "Fix now" weak cryptography findings on our target "orders-api": MD5 for password hashes and RSA key exchange in our Python service. Walk me through fixing them and confirming NightVision no longer reports them.
