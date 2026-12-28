# Commands and global events

## 10. Bot commands

Import `TelegramBotBase.Commands` for the command extensions.

```csharp
.CustomCommands(a =>
{
    a.Start("Starts the bot");
    a.Add("myid",    "Returns my device id");
    a.Help("Help"); a.Settings("Settings");
    a.Add("scoped", "Admin only", BotCommandScope.AllChatAdministrators());
    a.Add("de",     "Deutsch",    language: "de");
    // a.Clear(); a.Remove();
})
```

Upload the command list to Telegram when it changes:

```csharp
await bot.UploadBotCommands();
```

Handle them globally:

```csharp
bot.BotCommand += async (s, en) =>
{
    switch (en.Command)
    {
        case "/form1":
            await en.Device.ActiveForm.NavigateTo(new Form1());
            en.Handled = true;                 // stops the update from also hitting the active form
            break;
        case "/params":
            await en.Device.Send("Params: " + string.Join(", ", en.Parameters),
                                 replyTo: en.Device.LastMessageId);
            en.Handled = true;
            break;
    }
};
```

`/start` is **not** special-cased by the framework — it is just a registered command you handle in `BotCommand`
(the usual handler navigates back to the start form). Commands with parameters
(`/params 1 2 3`) are exposed via `en.Parameters` and `message.BotCommandParameters`. In groups Telegram may send
`/cmd@MyBot` — the framework strips the `@…` (`message.IsBotGroupCommand` tells you it happened).
Telegram must supply a bot-command entity at offset zero. `message.Command` is an alias for the full `MessageText`. Use `message.BotCommand` for the parsed command. The default loop raises `BotCommand` for registered commands on the first pass only.

For `hello /start`, the form receives ordinary text. For `/start /help`, only `/start` is dispatched and `/help` is a parameter. A command in a caption or callback payload does not trigger `BotCommand`.

Inspection: `bot.IsKnownBotCommand("/x")`, `bot.GetBotCommands()`, `bot.GetAllBotCommands()`.

---

## 11. Global bot events and settings

```csharp
bot.SessionEnds      += (s, e) => { /* e.DeviceId, e.Device, e.Reason */ };
bot.SessionBegins    += (s, e) => { /* e.DeviceId, e.Device */ };
bot.BotCommand       += async (s, en) => { /* en.Command, en.Parameters, en.Handled */ };
bot.UnhandledCall    += (s, e) => { /* e.RawData (callback value), e.Command, e.DeviceId, e.MessageId */ };
bot.Exception        += (s, e) => { /* e.Error, e.DeviceId, e.Device, e.Command */ };
bot.BotRelationChanged += (s, e) => { /* user blocked/unblocked the bot, added to chat … */ };

bot.SetSetting(ESettings.NavigationMaximum, 20);          // chained navigations per update (default 10)
bot.SetSetting(ESettings.SaveSessionsOnConsoleExit, true); // default false
bot.SetSetting(ESettings.HandleRelationChanges, true);     // default true
```

> **Unused settings:** `ESettings.LogAllMessages` and `ESettings.SkipAllMessages` are only *written* to
> `SystemSettings` in the `BotBase` ctor — nothing in the library ever reads them, so they currently have no effect.
> Configure retries via `RequestDispatcherSettings.MaxRetryAttempts`.

> **Unused events:** `bot.Message` (`MessageIncomeEventArgs`) is declared and `OnMessage(...)` exists, but the library
> never raises it — so it fires **zero** times, and `bot.SetSetting(ESettings.LogAllMessages, true)` does not make it
> fire. Same for `Device.MessageReceived`. Log incoming updates in a middleware step (§14) or a custom
> `IMessageLoopFactory` instead; `Device.MessageSent` and `Device.MessageDeleted` *do* fire.

`UnhandledCall` is your safety net for callback values no form handled — good place for a default
"unknown action" answer plus `await message.ConfirmAction()`.

---
