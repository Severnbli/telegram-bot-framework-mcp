---
name: telegrambotbase
description: Build Telegram bots with the TelegramBotBase .NET framework (forms, controls, builder, navigation, state, DI). Written for 8.0.0.
---

# TelegramBotBase 8.0.0

Use .NET 10 and Telegram.Bot 22.10.5.2. The guide follows [v8.0.0](https://github.com/MajMcCloud/TelegramBotFramework/tree/v8.0.0) at commit `5952b7a3`. Start with the relevant topic below and consult the pinned source for exact signatures.

```bash
dotnet add package TelegramBotBase --version 8.0.0
```

```csharp
using TelegramBotBase.Builder;

var bot = BotBaseBuilder.Create(apiKey).WithStartForm<StartForm>().Build();
await bot.Start();
Console.ReadLine();
await bot.Stop();
```

Read the API key from the environment. For a complete working bot, see the setup guide. For older bots, see the builder migration notes.

# Topics

- [2. Project setup and starter bot](references/setup.md)
- [3. Builder, migration, configuration and webhooks](references/builder.md)
- [4. Form lifecycle, input and attachments](references/forms.md)
- [5–6. Sending messages, buttons and callback data](references/messages.md)
- [7. Controls, data sources and views](references/controls.md)
- [8–9. Dialogs, modal forms and navigation](references/navigation.md)
- [10–11. Commands and global events](references/commands.md)
- [12. Sessions, state persistence and dependency injection](references/sessions.md)
- [13. Groups and channels](references/groups.md)
- [14–16. Message loops, threading, request dispatch and push updates](references/processing.md)
- [17–18. Hosting and extension packages](references/hosting.md)
- [19–20. Text formatting and localization](references/formatting.md)
- [21–22. Project layout and release checklist](references/checklist.md)
- [23–24. Troubleshooting and source paths](references/troubleshooting.md)

## 1. Mental model — the four core concepts

| Concept | Type | What it is |
|---|---|---|
| **Bot** | `BotBase` (sealed, created only via builder) | Root object. Owns sessions, bot commands, message loop factory, request dispatcher, state machine. Raises global events. |
| **Session** | `IDeviceSession` / `DeviceSession` | One per *chat* (user, group, channel). Keyed by chat id (`DeviceId`, negative for groups/channels). Holds `ActiveForm`, `PreviousForm`, `LastMessage`. |
| **Form** | `FormBase` (and subclasses) | The unit of UI + logic. Like a "page" or "screen". One active form per session. Everything you build is a form. |
| **Control** | `ControlBase` (and subclasses) | Reusable, stateful UI component attached to a form (`ButtonGrid`, `Label`, `TreeView`, `CalendarPicker`, …). |

**"Context sensitive"** means: the bot keeps a per-chat conversation state (which form is active, plus form fields),
and every incoming update is routed to that active form. Navigation between forms is explicit and asynchronous.

Message flow per update:

```
Telegram update
  → MessageClient (polling or HandleUpdateAsync for webhooks)
  → BotBase.Client_MessageLoop
      → acquire or restore IDeviceSession
      → loop (max ESettings.NavigationMaximum = 10):
            MessageLoopFactory.MessageLoop(bot, session, UpdateResult, MessageResult)
              → FormBaseMessageLoop: bot commands → PreLoad → LoadControls → Load → SentData
                                      → Edited → ActionControls → Action → RenderControls → Render
            repeat while session.FormSwitched
      → release the session

Outgoing API requests → RequestDispatcher → Telegram.Bot
```

---
