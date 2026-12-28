# Builder, migration, configuration and webhooks

## 3. Creating the bot — the builder

`BotBaseBuilder.Create(apiKey)` returns an `IBotBaseBuilder`. Choose a start form or factory before calling `Build()`. Each option can be set in any order. The last call for a setting wins.

```csharp
using TelegramBotBase.Builder;
using TelegramBotBase.Commands;

var bot = BotBaseBuilder.Create(apiKey)
    .WithStartForm<StartForm>()
    .CustomCommands(a =>
    {
        a.Start("Starts the bot");
        a.Add("help", "Shows help");
    })
    .UseJSON()
    .WithDefaultSessionLimits()
    .Build();

await bot.UploadBotCommands();
await bot.Start();
```

### 3.1 Quick start and migration to 8.0

```csharp
var bot = BotBaseBuilder.Create(apiKey).WithStartForm<StartForm>().Build();
await bot.Start();
```

Replace the old `QuickStart<T>(apiKey)` with the chain above. For a factory use `WithFormFactory(factory)`.
To discard queued updates on startup, add `ConfigureNetworking(n => n.DropPendingUpdates = true)`.
The defaults are direct networking, the form message loop, `DefaultRequestDispatcher`, only `/start`,
no persistence, the current language and sequential polling.

For a 7.x or preview bot, target `net10.0` and update the framework and its extension packages together. TelegramBotBase 8.0.0 uses Telegram.Bot 22.10.5.2 with Bot API 10.5 support.

| Older API | 8.0 replacement |
|---|---|
| `Create().WithAPIKey(key)` | `BotBaseBuilder.Create(key)` |
| Stage interfaces in custom extensions | Accept `this IBotBaseBuilder builder` and return `IBotBaseBuilder` |
| `DefaultMessageLoop()`, `NoProxy()`, `OnlyStart()`, `NoSerialization()`, `DefaultLanguage()`, `UseSingleThread()` | Omit these calls to use the defaults |
| `WithProxy(...)`, `WithHttpClient(...)`, `WithBotClient(...)` | `ConfigureNetworking(n => n.UseProxy(...))`, `n.UseHttpClient(...)` or `n.UseBotClient(...)` |
| `UseDefaultRequestDispatcher()` | Omit it or pass a `RequestDispatcherSettings` instance |
| `ESettings.MaxNumberOfRetries`, `DeviceSession.MaxNumberOfRetries` | `UseDefaultRequestDispatcher(new RequestDispatcherSettings { MaxRetryAttempts = 5 })` |
| `Device.Api(...)`, `Device.KickUser(id)` | `Device.Dispatch(...)` with `TelegramBotBase.Sessions`, `Device.BanUser(id)` |
| `Sessions.EndSession(id)` | `await bot.Sessions.EndSessionAsync(id)` |
| `UseSimpleJSON(...)`, `SimpleJsonStateMachine` | `UseJSON(...)`, `JsonStateMachine` |
| `Custom(localization)` | `UseLanguage(localization)` |

Language selection takes effect at `Build()`. Null arguments fail immediately. A second successful build requires a new builder.

### 3.2 Every builder option

| Setting | Methods |
|---|---|
| API key | `BotBaseBuilder.Create(apiKey)` |
| Message loop | `DefaultMessageLoop(IExternalActionManager)` · `MinimalMessageLoop()` · `FullMessageLoop(IExternalActionManager?)` · `MiddlewareMessageLoop(l => l.UseForms()…)` · `CustomMessageLoop(IMessageLoopFactory)` · `CustomMessageLoop<T>()` |
| Start form | `WithStartForm<T>()` / `WithStartForm(Type)` · `WithServiceProvider<T>(IServiceProvider)` / `WithServiceProvider(Type, IServiceProvider)` · `WithFormFactory(IFormFactory)` |
| Networking | `ConfigureNetworking(n => n.UseProxy(address))` · `UseProxy(host, port)`, `UseHttpClient(client)`, `UseBotClient(client)`, `Timeout` and `DropPendingUpdates` on the networking options |
| Dispatcher | `UseDefaultRequestDispatcher(RequestDispatcherSettings)` · `UseFullRequestDispatcher(settings?)` · `UseDirectDispatcher()` · `UseCustomRequestDispatcher(IRequestDispatcher \| Func<MessageClient,IRequestDispatcher>)` |
| Commands | `NoCommands()` · `DefaultCommands()` (start/help/settings) · `CustomCommands(a => …)` |
| Serialization | `UseJSON(path?, fallbackForm?)` · `UseXML(path?, fallbackForm?)` · `UseSerialization(IStateMachine)` |
| Language | `UseEnglish/German/Persian/Russian/Ukrainian/Belarusian()` · `UseLanguage(Localization)` |
| Threading | `UseThreadPool()` · `UseThreadPool(workerThreads, ioThreads)` |
| Updates | `WithWebhook(url, secretToken)` or polling |
| Sessions | `WithDefaultSessionLimits()` · `WithSessionLimits(limits => limits.MaxSessions = 5000)` |

By default sessions stay in memory until they end. `WithDefaultSessionLimits()` evicts idle sessions after 30 minutes and caps the cache at 10,000 sessions. The sweeper runs every minute.
`Build()` uses the message loop’s `ConfigureUpdateTypes()` to set the allowed updates.

Use a fresh builder for each bot. `Create` rejects a blank token. `Build()` validates the configuration and reports problems together in `BotBaseBuilderException.Errors`. Check the start form, networking, session limits and receiving mode.

### 3.3 Run loop / lifetime

```csharp
await bot.Start();          // starts long polling; returns immediately
Console.ReadLine();
await bot.Stop();           // stops polling + saves session states
```

`bot.Start()` also: loads saved session states (if a state machine is configured) and, when
`ESettings.SaveSessionsOnConsoleExit` is on, registers a console handler that saves states on exit.

### 3.4 Decision guide: which option when?

**Message loop**

| Situation | Choose |
|---|---|
| Normal bot with forms, buttons and controls | Default form loop |
| Callbacks from messages sent outside a form (notifications, broadcasts) | `DefaultMessageLoop(eam)` + ActionManager (§18) |
| Very small bot that only reacts to text | `MinimalMessageLoop()` |
| Needs update types the default loop drops (polls, chat member updates, …) | `FullMessageLoop()` |
| Auth gate, logging, inline queries, custom order of steps | `MiddlewareMessageLoop(...)` |
| Completely custom pipeline | `CustomMessageLoop(IMessageLoopFactory)` |

**Request dispatcher**

| Situation | Choose |
|---|---|
| Default, small to medium bots | Default dispatcher (concurrency cap + 429 retry) |
| Broadcasts, many chats/groups, risk of hitting Telegram limits | `UseFullRequestDispatcher(settings)` (per-chat/per-group/global rate limits) |
| Tests or your own throttling outside the library | `UseDirectDispatcher()` |
| Logging/metrics around every API call | `UseCustomRequestDispatcher(...)` wrapping a built-in one |

**Threading**

| Situation | Choose |
|---|---|
| Default; forms use shared state; order of messages matters | Sequential polling by default |
| Many users at once, slow handlers (I/O, external APIs), thread-safe code | `UseThreadPool()` |

**Serialization (session state)**

| Situation | Choose |
|---|---|
| Prototype; losing state on restart is fine | Omit serialization |
| Single instance, simple or complex form fields | `UseJSON(path)` |
| Existing XML tooling | `UseXML(path)` |
| Several instances / containers / a database already exists | MSSQL or PostgreSql serializer extension |
| Upgrading from an old version with Newtonsoft state files | `UseNewtonsoftJson(...)` |
| Forms created through DI (constructor parameters) | any of the above **plus** `fallbackForm` |

**Start form / form creation**

| Situation | Choose |
|---|---|
| Forms with a parameterless constructor | `WithStartForm<T>()` |
| Forms need services (DbContext, HttpClient, …) | `WithServiceProvider<T>(sp)` + `NavigateTo<T>()` |
| Own creation logic | `WithFormFactory(IFormFactory)` |

**Base class for a form**

| Situation | Choose |
|---|---|
| Menu or screen that should not leave old messages behind | `AutoCleanForm` |
| Bot used in private chats and groups | `SplitterForm` as start form |
| Group moderation (join/leave, edits) | `GroupForm` |
| Ask for one value / Yes-No / short notice | `PromptDialog` / `ConfirmDialog` / `AlertDialog` |
| Deep menus with a "Back" button | `NavigationController` |
| Anything else | `FormBase` |

---

### 3.5 Webhooks with ASP.NET Core

Use an HTTPS endpoint reachable by Telegram. `Start()` registers it using the configured allowed updates and `DropPendingUpdates`. The app hosts the HTTP route. This minimal handler waits for processing before returning success.

```csharp
using System.Text.Json;
using Telegram.Bot;
using Telegram.Bot.Types;
using TelegramBotBase.Builder;

var bot = BotBaseBuilder.Create(apiKey)
    .WithStartForm<StartForm>()
    .WithWebhook(publicWebhookUrl, webhookSecret, deleteOnStop: true)
    .Build();

app.MapPost("/bot/webhook", async (HttpRequest request) =>
{
    if (!request.Headers.TryGetValue("X-Telegram-Bot-Api-Secret-Token", out var secret)
        || secret.Count != 1 || !bot.IsValidWebhookSecret(secret[0]))
        return Results.Unauthorized();
    if (!request.HasJsonContentType())
        return Results.StatusCode(415);

    Update? update;
    try
    {
        update = await JsonSerializer.DeserializeAsync<Update>(
            request.Body, JsonBotAPI.Options, request.HttpContext.RequestAborted);
    }
    catch (JsonException)
    {
        return Results.BadRequest();
    }
    if (update is not { Id: > 0 }) return Results.BadRequest();
    await bot.HandleUpdateAsync(update, request.HttpContext.RequestAborted);
    return Results.Ok();
});
```

Start the bot once during host startup and await `Stop()` on shutdown. Webhook delivery serializes updates per device. Other devices can run concurrently. Choose either `WithWebhook` or `UseThreadPool`. The secret accepts 1–256 ASCII letters, digits, underscores or hyphens. Optional `maxConnections` accepts 1–100. A `certificateFactory` supplies a fresh certificate stream per registration.

The default `deleteOnStop: false` keeps the registration. Before switching to polling, delete the existing webhook or stop gracefully with `deleteOnStop: true`.

For a queued handler, see `Examples/BotAndWebApplication/BotStuff/TelegramWebhook.cs`. It returns 200 after enqueueing, 503 when full or shutting down, and drains accepted updates on shutdown. A crash can lose acknowledged updates in the in-memory queue.
