# Spudle rename — approved scope, Nov 6 2026 2:59 PM PT

Goal: Replace Spudpocalypse branding with Spudle in the next development pass.
User: Spud and game players.
Scope: game title/UI/copy, logo and branded assets, window/export/executable names, current docs, build scripts, verification names/references, and desktop shortcut at next install. Audit case-insensitive old-name references including assets and filenames. Report any intentional technical compatibility references rather than blindly replacing them.
Compatibility: preserve existing saves/settings; old save directory/identifiers may remain internally or require a tested migration/fallback. Never reset progress. Test loading an old save, restart persistence, and current branding.
Out of scope: rewriting git history or renaming the GitHub repository / external Cursor Project without a separate coordinated decision. Track those old external names explicitly.
Stack: existing Godot project, same M7 Project workstream.
Milestones: inventory; rename with regression coverage; visual/export proof; Dev Desk review; next approved PC install.
Done when: player-facing/current source branding is Spudle; remaining old strings are documented compatibility/external exceptions; old-save load and persistence tests pass; CI green; logo/title/export/shortcut proofs reviewed.
Scheduling: NEXT pass. Do not interrupt current eb7386f installation; that staged build retains old branding.
