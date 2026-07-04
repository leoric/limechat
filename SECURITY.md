# Security Policy

## Supported Code

Security fixes are made on the current modernization branch. Historical
upstream releases are not maintained by this fork.

## Reporting a Vulnerability

Please avoid opening a public issue for a suspected vulnerability. Prefer
GitHub's private vulnerability reporting feature for this repository. If that
feature is unavailable, contact the fork maintainer at
<github@conserata.com>.

Include the affected version or commit, macOS version, reproduction steps, and
the potential impact. Do not include IRC passwords, API keys, chat history, or
other personal data in a report.

## Security Scope

LimeChat connects to third-party IRC networks and, when explicitly configured,
to ImgBB for image uploads. Traditional IRC, DCC, and third-party upload
services have security and privacy properties outside this project's control.
Use TLS for IRC connections and verify the destination before transferring
files or uploading images.
