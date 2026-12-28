# Project layout and release checklist

## 21. Recommended project layout

```
MyBot/
├─ Program.cs                 builder + bot events + lifetime
├─ Config.cs                  config load/save (never commit secrets)
├─ Forms/
│  ├─ Start.cs                SplitterForm: routes private/group/channel
│  ├─ Menu.cs                 AutoCleanForm main menu
│  └─ …
├─ Controls/                  custom ControlBase subclasses
├─ Services/                  your domain services (registered in DI)
└─ Data/                      EF Core DbContext / repositories
```

---

## 22. Checklist before shipping

- [ ] API key from env var / user secrets / config — **not** source.
- [ ] `await bot.Start()` is awaited and the process stays alive (`ReadLine`, `Task.Delay(-1)`, or `IHostedService`).
- [ ] `await bot.Stop()` on shutdown (saves session states).
- [ ] Every `Action` handler answers the callback: `await message.ConfirmAction()`.
- [ ] `message.Handled = true` set when an action is consumed; guard `if (message.Handled) return;` at the top.
- [ ] Callback data ≤ 64 bytes; message text ≤ 4096 (split or truncate).
- [ ] Controls created in `Init`, added with `AddControl` (not `Controls.Add`).
- [ ] Navigation from a modal dialog avoided (`OpenModal` + `CloseForm`, or navigate from the dialog itself).
- [ ] Forms that must survive restarts have a parameterless ctor and `[SaveState]` fields (or `fallbackForm` set).
- [ ] DI forms navigated with `NavigateTo<T>()` from `TelegramBotBase.DependencyInjection`.
- [ ] `UseThreadPool` only if handlers are thread-safe; otherwise keep sequential polling.
- [ ] `bot.Exception` and `bot.UnhandledCall` handlers wired for observability.
- [ ] Logging wired to a middleware step / custom message loop — `bot.Message` and `ESettings.LogAllMessages` are dead, see §11.

---
