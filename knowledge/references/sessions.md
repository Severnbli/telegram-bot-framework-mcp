# Sessions, state persistence and dependency injection

## 12. Sessions, state persistence and DI

### 12.1 Sessions

```csharp
foreach (var (chatId, session) in bot.Sessions.SessionList) { … }
bot.Sessions.GetUserSessions();     // chatId > 0
bot.Sessions.GetGroupSessions();    // chatId < 0
bot.Sessions.GetSession(chatId);
await bot.Sessions.StartSession(chatId);
await bot.Sessions.EndSessionAsync(chatId);
await bot.SentToAll("Maintenance in 5 minutes.");
```

`SessionEnds` exposes `ESessionEndReason`. `Manual` closes the active form and discards saved state. `Idle` and `Capacity` dispose forms without `Closed` and preserve state when configured. Restoring an evicted session continues it without a new `SessionBegins` event.

With session limits enabled, `await bot.Sessions.EvictSessions()` runs a manual eviction pass.
Active updates and forms marked `[KeepAlive]` or returning `false` from `CanEvict` prevent eviction.
With persistence configured, the next update restores an evicted session. Otherwise it starts with the start form.

### 12.2 Persisting form state across restarts

Replace `UseSimpleJSON(...)` with `UseJSON(...)` using the same path and fallback form.
Existing SimpleJSON files retain their format.

```csharp
.UseJSON()                                   // states.json in the current directory
.UseJSON(@"C:\data\states.json", fallbackForm: typeof(Menu))
.UseXML()
.UseSerialization(myStateMachine)            // or a DB serializer from the extension packages
```

Mark what to keep:

```csharp
[SaveState] public long UserId { get; set; }

[IgnoreState]                       // never serialize this form
public class VolatileForm : FormBase { }
```

Or take full control with `IStateForm` (`LoadState(LoadStateEventArgs)` / `SaveState(SaveStateEventArgs)` —
`e.Get/GetInt/GetObject`, `e.Set(...)`).
`IStateMachine` = `SaveFormStates(SaveStatesEventArgs)` + `LoadFormStates()` for custom stores.
With session limits, `IDeviceStateMachine` loads a device on its first update, saves individual evictions and removes state on manual termination. Implement `LoadFormState(deviceId)`, `SaveFormState(state)` and `RemoveFormState(deviceId)` alongside the bulk methods. The database serializers support this mode. Without limits the framework uses bulk loading and saving.

DB-backed options: `TelegramBotBase.Extensions.Serializer.Database.MSSQL` (`.UseSqlDatabase(...)`) /
`.PostgreSql` (`.UsePostgreSqlDatabase(...)`);
legacy Newtonsoft: `TelegramBotBase.Extensions.Serializer.Legacy.NewtonsoftJson` (`.UseNewtonsoftJson(...)`).

For PostgreSQL, import `TelegramBotBase.Extensions.Serializer.Database.PostgreSql` and call
`UsePostgreSqlDatabase(connectionString)`. For SQL Server, import `TelegramBotBase.Extensions.Serializer.Database.MSSQL`
and call `UseSqlDatabase(connectionString)`. Both accept an optional `fallbackForm` and `tablePrefix` (default `tgb_`).
With session limits enabled, apply the package's database setup script and check the `deviceId` index on existing tables.

> Forms resolved via DI (constructor injection) cannot be re-created by the state machine — it needs a
> parameterless constructor. Provide a `fallbackForm` for those.

### 12.3 Dependency injection

```csharp
var services = new ServiceCollection()
    .AddDbContext<BotDbContext>(x => x.UseInMemoryDatabase("TelegramBotBase"))
    .AddSingleton<IWeatherService, WeatherService>();

var sp = services.BuildServiceProvider();

var bot = BotBaseBuilder.Create(apiKey)
    .WithServiceProvider<StartForm>(sp)     // ← key call
    .NoCommands()
    .Build();
```

```csharp
using TelegramBotBase.DependencyInjection;

public class StartForm : FormBase
{
    private readonly BotDbContext _db;
    public StartForm(BotDbContext db) => _db = db;

    public override async Task Action(MessageResult message)
    {
        // DI-aware navigation: the new form gets its own service scope
        var next = await this.NavigateTo<ConfirmationForm>();
        if (next is null) await Device.Send("Could not open ConfirmationForm");
    }
}
```

Each form gets its own `IServiceScope` (created by `ServiceProviderFormFactory`) that is disposed when the form
closes — so scoped services like `DbContext` are safe per form. Navigate with the
`TelegramBotBase.DependencyInjection.Extensions` overloads (`NavigateTo<T>()` / `NavigateTo(Type)`), **not** `new T()`.
Custom factories: `DefaultFormFactory`, `LambdaFormFactory`, `ServiceProviderFormFactory`, or roll your own
`IFormFactory` (`CreateStartForm()`, `CreateForm(Type)`, `CreateForm<T>()`).

---
