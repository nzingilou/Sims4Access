# UI audit follow-ups

`flash/TooltipManager_patched.as`:

- `A11yCollectFocusables`, `A11yNotebookRow`, `A11yNotebookDetail`, `A11yCompositeRow`, `A11yInformational`: Notebook's three expandable entry wrappers expose the native button, then currently expanded entries and text. Secret/scandal content additionally requires a positive native clipping rectangle. No protected expansion methods or undiscovered data are read.
- `A11yOccultPower`, `A11yCollectFocusables`, `A11yFocusHover`, `A11yAuditedLabel`: native occult power subclasses expose their visible minus control, announce its native power/removal wording, retain hover while entering it and release the owner when leaving. No power selection, visibility, rank or refund state is synthesized.
- `A11yAuditedLabel`: Social Bunny reaction summaries resolve the current data index through the native layout, then use `SocialMediaStaticData.GetPostReaction` for localized names and native counts. Summary Enter remains read-only.
- `A11yCompositeRow`, `A11yCollectFocusables`, `A11yActivate`, `A11yAuditedLabel`: the small-business career expander and visible employer grid are reachable. Quit is its own native button with employment context; employer-summary Enter only reads. Owner/employee visibility remains native.
- `A11yStaffSkill`, `A11yNativeTooltipData`, `A11yAuditedLabel`: visible staff-report skill holders expose native title, level, training/skill-up state and description, with employee context. Staff-summary Enter only reads.
- `A11yGuideTraitDescription`, `A11yGuideTraitListDialog`, `A11yNativePlain`: guided CAS trait choices append their native description with current Sim tokens. Original selection values and conflict filtering are preserved; an unavailable native definition falls back to the original name.

`A11yAnnounceDisplay` uses the composed native label once instead of appending the same action tooltip again.

No additional movie overrides, message listeners or shortcuts. The shared template must be rebuilt into both standard and UI Cheats packages. Tests: `test_ui_audit_followups.js` (17 cases), existing navigation, guided CAS, recipe, purchase, scanner and compatibility suites. Fixtures execute the changed source bodies; actual native hover, layout and gameplay still need in-game verification.

The audit reports record the pre-fix findings. Their private omission fixtures belong to that historical snapshot; the production regression above now checks the corrected behavior. No additional unproven findings from those reports were turned into runtime code.
