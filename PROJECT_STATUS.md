# ThamesDesk

Private deployment CLI. Import, rename, brief, issue and metadata complete. Desktop verification and release pending issue #1. Use the existing noVNC interface. README discovery sections complete. Private login page excluded from indexing. New UI skipped. Screenshots, GIF and video deferred until a working desktop can be recorded. Graphify unavailable.

Public HTTPS requested. Local Windows 5.1 preflight and validator tests passed. Public HTTPS and authenticated noVNC access verified. Profile persistence after restart and certificate renewal remain unverified. No release until verified.

The README uses the ThamesDesk river mark and a native Mermaid diagram. The Mermaid CLI was unavailable locally, so workflow.png was skipped. Source is in docs/media/workflow.mmd.


The VPS reported Chromium namespace permission errors. Repair-ThamesDesk.ps1 now tests an isolated Chromium render before replacing the startup script. On 27 December 2026 the VPS passed the sandbox and renderer checks. Chromium loaded ipinfo.io/country in an encrypted noVNC session and returned GB.
