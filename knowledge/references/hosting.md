# Hosting and extension packages

## 17. Hosting

**Console:**

```csharp
await bot.Start();
Console.ReadLine();
await bot.Stop();
```

**ASP.NET Core / Worker Service** (`Examples/BotAndWebApplication`):

```csharp
public class BotBackgroundTask : IHostedService
{
    public BotBase BotBaseInstance { get; }
    public BotBackgroundTask(ILogger<BotBackgroundTask> log) { Logger = log; BotBaseInstance = Build(); }

    public async Task StartAsync(CancellationToken ct)
    {
        await BotBaseInstance.UploadBotCommands();
        await BotBaseInstance.Start();
    }
    public async Task StopAsync(CancellationToken ct)
    {
        await BotBaseInstance.SentToAll("Bot shutting down.");
        await BotBaseInstance.Stop();
    }
}

builder.Services.AddHostedService<BotBackgroundTask>();
```

---

## 18. Extensions packages

| Package | Adds |
|---|---|
| `TelegramBotBase.Extensions.Images` | `Device.SendPhoto(Image\|Bitmap, name, …)`, `image.ToStream(format)` (`System.Drawing.Common`, Windows-only on .NET 6+) |
| `TelegramBotBase.Extensions.Images.IronSoftware` | same via IronSoftware drawing (third-party licence!) |
| `TelegramBotBase.Extensions.ActionManager` | `ExternalActionManager` — global handlers for unhandled callback values |
| `TelegramBotBase.Extensions.Serializer.Database.MSSQL` / `.PostgreSql` | DB-backed `IStateMachine` |
| `TelegramBotBase.Extensions.Serializer.Legacy.NewtonsoftJson` | `UseNewtonsoftJson(...)` state machine |

**ActionManager** — handle callbacks from messages the bot sent *outside* any form (notifications, broadcasts):

```csharp
using TelegramBotBase.Extensions.ActionManager;
using TelegramBotBase.Extensions.ActionManager.Actions;

var eam = ExternalActionManager.Configure(a =>
{
    a.AddInt32Action("test",  async (value, cd, ur, mr) => await mr.Device.Send($"int {value}"));
    a.AddGuidAction ("test2", async (value, cd, ur, mr) => await mr.Device.Send($"guid {value}"));
    a.AddStartsWithAction("test3", async (value, ur, mr) => await mr.Device.Send($"starts {value}"));
});

// wire it in:
.DefaultMessageLoop(eam)          // or FullMessageLoop(eam) / middleware .UseForms(eam)

// and build the buttons with matching serialized CallbackData:
var bf = new ButtonForm();
bf.AddButtonRow(new ButtonBase("1. Test", Int32Action.GetCallback("test", 123)));
bf.AddButtonRow(new ButtonBase("2. Test", GuidAction.GetCallback("test2", Guid.NewGuid())));
bf.AddButtonRow(new ButtonBase("3. Test", "test3"));
```

Action kinds: `AddStringAction`, `AddInt32Action`, `AddInt64Action`, `AddGuidAction` (all
`(value, CallbackData, UpdateResult, MessageResult)`), plus `AddStartsWithAction` / `AddEndsWithAction`
(`(string, UpdateResult, MessageResult)`).

**Navigation actions** — open a form directly from such a callback and inject the value into it:

```csharp
var eam = ExternalActionManager.Configure(a =>
{
    a.AddInt32Navigation<OrderForm>("order", f => f.OrderId);            // sets property, navigates
    a.AddGuidNavigation<TicketForm>("ticket", (f, id) => f.TicketId = id);
    a.AddStartsWithNavigation<SearchForm>("q_", f => f.Query);
});
// Button: new ButtonBase("Open order", Int32Action.GetCallback("order", 42))
```

Variants: `AddStringNavigation`, `AddInt32Navigation`, `AddInt64Navigation`, `AddGuidNavigation`,
`AddStartsWithNavigation`, `AddEndsWithNavigation` (generic `<TForm>` or `Type` overloads).

---
