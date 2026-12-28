# Message loops, threading, request dispatch and push updates

## 14. Message loops (choosing your processing pipeline)

| Loop | Update types | Notes |
|---|---|---|
| `FormBaseMessageLoop` | Message, EditedMessage, BusinessMessage, EditedBusinessMessage, CallbackQuery | The right default. Full form event set. |
| `MinimalMessageLoop()` | all | Only calls `Load`. Handle commands yourself. |
| `FullMessageLoop()` | all | Same form pipeline as the default loop with all update types enabled. |
| `MiddlewareMessageLoop(l => …)` | you decide | Composable pipeline. |
| `CustomMessageLoop(impl)` | you decide | Implement `IMessageLoopFactory`. |

### Middleware pipeline

```csharp
using TelegramBotBase.MessageLoops.Extensions;

.MiddlewareMessageLoop(ml => ml
    .Use(async (container, next) =>                 // custom middleware: auth gate
    {
        var from = container.UpdateResult.Message?.From;
        if (from is not null && Allowed(from.Id)) await next();
    })
    .UseValidUpdateTypes(UpdateType.Message, UpdateType.EditedMessage, UpdateType.CallbackQuery)
    .UseBotCommands()
    .UseForms())                                    // full form events (optionally pass IExternalActionManager)
```

Available steps: `Use(...)`, `UseValidUpdateTypes(params UpdateType[])`, `UseBotCommands()`, `UseForms(mgr?)`,
`UsePreLoad()`, `UseLoad()`, `UseAttachments(params MessageType[])`, `UseAllAttachments()`, `UseActions()`,
`UseRender()`, `UseActionManager(mgr)`.

Inline-query example (needs `UpdateType.InlineQuery` so the polling subscription includes it):

```csharp
.MiddlewareMessageLoop(ml => ml
    .UseValidUpdateTypes(UpdateType.InlineQuery)
    .Use(async (c, next) => { var q = c.UpdateResult.RawData.InlineQuery.Query; /* … */ await next(); }))
```

### Custom loop

```csharp
public class MyLoop : IMessageLoopFactory
{
    public UpdateType[] ConfigureUpdateTypes() => new[] { UpdateType.Message, UpdateType.CallbackQuery };
    public Task MessageLoop(BotBase bot, IDeviceSession session, UpdateResult ur, MessageResult mr)
        => session.ActiveForm.Load(mr);
}
```

---

## 15. Threading and rate limiting

```csharp
.UseThreadPool()        // concurrent updates; forms must be thread-safe, order not guaranteed
.UseThreadPool(20, 10)  // worker / IO threads
```

```csharp
.UseFullRequestDispatcher(new RequestDispatcherSettings
{
    MaxConcurrentRequests = 20, MaxRetryAttempts = 5, RespectRetryAfterHeader = true,
    GlobalPauseOn429 = true,
    MaxRequestsPerSecond = 30, MaxRequestsPerSecondPerChat = 1, MaxRequestsPerMinutePerGroup = 20,
    ChatLimiterCacheTimeout = TimeSpan.FromMinutes(5), GroupLimiterCacheTimeout = TimeSpan.FromMinutes(10)
})
.UseDirectDispatcher()           // no throttling at all
.UseCustomRequestDispatcher(c => new LoggingRequestDispatcher(new FullRequestDispatcher(new(), c)));
```

A custom `IRequestDispatcher` implements four overloads. Provide `Dispatch` and `Dispatch<T>` for device-scoped and bot-wide calls. Forward the cancellation token and `RequestPriority` to the wrapped dispatcher.

The default dispatcher limits concurrency to 30 and retries HTTP 429 up to three times. The full dispatcher also applies per-second limits of 30 globally, five per chat and one per group, plus 20 per minute per group. `GlobalPauseOn429` defaults to false. Direct dispatch skips queueing and retries.

When requests compete for a slot, the dispatcher serves `RequestPriority.Critical` first, then `UI`, `Normal` and `Background`. Waiting requests move up one level after each `PriorityAgingInterval` (two seconds by default).

```csharp
using TelegramBotBase.RequestDispatchers;

// Inside a form
await Device.Send("Saved!", priority: RequestPriority.UI);
await Device.Send("Weekly digest", priority: RequestPriority.Background);
```

**Performance rules:** `async` all the way down; never `.Result`/`.Wait()`/`Thread.Sleep` inside a form; offload CPU
work with `Task.Run`; with `UseThreadPool` avoid shared mutable state (or lock it).

---

## 16. Pushing updates without user interaction

```csharp
var timer = new System.Timers.Timer(5000);
timer.Elapsed += async (s, e) =>
{
    foreach (var kv in bot.Sessions.SessionList)
    {
        if (kv.Value.ActiveForm.GetType() != typeof(LiveStatusForm)) continue;
        await bot.InvokeMessageLoop(kv.Key);            // re-runs the full loop for that chat
    }
};
timer.Start();
```

`bot.InvokeMessageLoop(deviceId)` or `bot.InvokeMessageLoop(deviceId, customMessageResult)`.
An evicted session can be restored first. A missing session is skipped. With the default loop, edit the tracked message in `Render` to avoid duplicate sends.
(See `Examples/AsyncFormUpdates`.)

---
