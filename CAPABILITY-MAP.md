# Notification Rules for macOS

A local menu bar utility for acting on selected events and reducing notification clutter. The proposed first target is this Mac, running macOS 27.2.1. The app would start with its Dock icon hidden, an independent Settings window, and optional Dock visibility and Open at Login.

| Module | Responsibility | Depends on |
| --- | --- | --- |
| app-shell | Menu bar controls, Settings window, Dock visibility, launch at login, and a global pause | — |
| rule-engine | Apply keep-last-N, age limits, and source-specific supersession rules to captured items. Preview matches before enabling automatic actions. | app-shell |
| notification-access | Test what Notification Center exposes through Accessibility on the target Mac. Enable native dismissal only when the UI exposes a reliable action and the intended item can be identified. | app-shell, rule-engine |
| airdrop | Toggle routing of verified, completed AirDrop files to a selected folder. Resolve name collisions without overwriting and optionally show a receipt with a Reveal in Finder action. Validate file provenance before enabling unattended routing. | app-shell |
| link-archive | Save exposed article URLs before clearing captured items. Start with Markdown and CSV exports. Add email or app links when an integration can resolve the specific item reliably. | rule-engine |
| calendar | Use authorized calendar data to determine when an event occurrence ends. Clear a native alert only when it can be matched to that occurrence and dismissed reliably. | rule-engine, notification-access |
| reminders | Persist a snooze time for a captured item and deliver an app-owned reminder. Offer an app-owned digest without changing the source app’s notification settings. | rule-engine |

Build order. Start with the app shell and an early read-only Accessibility probe on this Mac. Use the probe to decide whether native cleanup can ship. Build the rule engine and the first supported integration, favoring AirDrop file routing if completed receipts can be identified reliably. Add link archiving, calendar cleanup, and reminders as their source data becomes available.

## Platform findings

- Apple’s User Notifications API manages an app’s own delivered and scheduled notifications. General third-party interception, suppression before display, payload extraction, and native snoozing are unavailable through that API. [Apple User Notifications documentation](https://developer.apple.com/documentation/usernotifications/unusernotificationcenter)
- Accessibility can inspect exposed UI and enumerate its actions with user permission. The first probe should check app identity, timestamps, grouping, and per-item dismiss actions. Each of those is unverified on this Mac. [Apple Accessibility API](https://developer.apple.com/documentation/applicationservices/axuielement_h)
- AirDrop already accepts transfers between devices on the same Apple Account. Other senders may require acceptance and an AirDrop code. Prompts can appear in Finder or Notification Center. Routing completed files is a separate operation. Auto-accept for everyone and suppression of the original prompt remain outside the first release. [Apple AirDrop guidance](https://support.apple.com/en-euro/guide/mac-help/mh35868/27/mac/27)
- Launch at login can use Service Management, with registration status reflected in Settings. [Apple background-process guidance](https://developer.apple.com/documentation/appkit/managing-ongoing-background-processes-in-your-mac)

## Later rule ideas

- Keep the latest status per build, shipment, or download when the source provides a stable identifier. Start with explicit rules for what supersedes what.
- Pin selected captured items so retention rules skip them.
- Collect repeated low-priority items into a scheduled digest, with a count and a link to the captured history.
