# Build Within: PARKED

**Status:** Parked by Karthik on Dec 7, 2026, 11:44 AM PT. This app will not be submitted to the App Store for now.

**This branch:** `archive/mac-ai-jan-2026` is a snapshot of the newer Mac-only code from Jan 4, 2026. That code was found in Cursor worktrees on Karthik's Mac and was never pushed to GitHub. It adds AI features on top of `main`:
- Onboarding that generates a workout program with OpenAI GPT-4o.
- An AI recipe generator (GPT-3.5-turbo).
- Voice input for logging sets (OpenAI Whisper).
- A Settings screen where the user enters their own OpenAI API key, stored in the Keychain.

`main` still holds the earlier version from Dec 31, 2025, which has no AI features.

**Audit summary:** The audit found the code builds cleanly (GitHub copy, Xcode 27.2, iPhone 17 Pro simulator). It also found unfinished screens, placeholder exercise videos, and incomplete program content. Getting the GitHub version ready for review would take about 15–25 hours, and the AI version about 40–70 hours. See the audit notes, `audit.md`.

**⚠️ The OpenAI key must be revoked.** The Mac copies had a real OpenAI API key in the shared Xcode scheme (`BuildWithin.xcodeproj/xcshareddata/xcschemes/BuildWithin.xcscheme`). It was removed before this branch was committed and replaced with an empty `OPENAI_API_KEY` placeholder. The original key is still in the worktrees on the Mac, so revoke or rotate it in the OpenAI dashboard.
