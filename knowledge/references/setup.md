# Project setup and starter bot

## 2. Project setup

```bash
dotnet new console -n MyBot
cd MyBot
dotnet add package TelegramBotBase --version 8.0.0
```

`.csproj` minimum:

```xml
<PropertyGroup>
  <OutputType>Exe</OutputType>
  <TargetFramework>net10.0</TargetFramework>
  <ImplicitUsings>enable</ImplicitUsings>
  <Nullable>enable</Nullable>
</PropertyGroup>
```

Get an API key from **@BotFather** (`/newbot`). Never hard-code it:

```csharp
var apiKey = Environment.GetEnvironmentVariable("API_KEY")
             ?? throw new Exception("API_KEY is not set");
```

### 2.1 Copy-paste template: a new bot in 5 minutes

Three files and a working bot. It has `/start`, a main menu that cleans up after itself, a form that takes text
input and error logging.

**`Program.cs`**

```csharp
using MyBot.Forms;
using TelegramBotBase.Builder;
using TelegramBotBase.Commands;

var apiKey = Environment.GetEnvironmentVariable("API_KEY")
             ?? throw new Exception("API_KEY is not set");

var bot = BotBaseBuilder
    .Create(apiKey)
    .WithStartForm<StartForm>()
    .CustomCommands(c =>
    {
        c.Start("Starts the bot");
        c.Add("menu", "Opens the main menu");
    })
    .UseJSON(Path.Combine(AppContext.BaseDirectory, "states.json"))
    .UseEnglish()
    .Build();

bot.BotCommand += async (s, e) =>
{
    switch (e.Command)
    {
        case "/start":
            await e.Device.ActiveForm.NavigateTo(new StartForm());
            e.Handled = true;
            break;
        case "/menu":
            await e.Device.ActiveForm.NavigateTo(new MenuForm());
            e.Handled = true;
            break;
    }
};

bot.Exception += (s, e) => Console.Error.WriteLine($"[{e.DeviceId}] {e.Error}");

await bot.UploadBotCommands();
await bot.Start();

Console.WriteLine("Bot running. Press ENTER to stop.");
Console.ReadLine();
await bot.Stop();
```

**`Forms/StartForm.cs`**: the entry point. It greets the user and goes on to the menu.

```csharp
using TelegramBotBase.Base;
using TelegramBotBase.Form;

namespace MyBot.Forms;

public class StartForm : FormBase
{
    public override async Task Load(MessageResult message)
    {
        await Device.Send($"Welcome, {message.Message?.From?.FirstName}!");
        await NavigateTo(new MenuForm());
    }
}
```

**`Forms/MenuForm.cs`**: the main menu, built on `AutoCleanForm` with an inline keyboard.

```csharp
using TelegramBotBase.Base;
using TelegramBotBase.Enums;
using TelegramBotBase.Form;

namespace MyBot.Forms;

public class MenuForm : AutoCleanForm
{
    public MenuForm() => DeleteMode = EDeleteMode.OnLeavingForm;

    public override async Task Action(MessageResult message)
    {
        if (message.Handled) return;
        await message.ConfirmAction();

        switch (message.RawData)
        {
            case "name":
                message.Handled = true;
                var pd = new PromptDialog("What is your name?");
                pd.Completed += async (s, e) => await Device.Send($"Nice to meet you, {pd.Value}!");
                await OpenModal(pd);
                break;

            case "about":
                message.Handled = true;
                await Device.Send("Built with TelegramBotBase.");
                break;
        }
    }

    public override async Task Render(MessageResult message)
    {
        var bf = new ButtonForm();
        bf.AddButtonRow(new ButtonBase("Tell me your name", "name"));
        bf.AddButtonRow(new ButtonBase("About", "about"),
                        new ButtonBase("GitHub", "gh", "https://github.com/MajMcCloud/TelegramBotFramework"));
        await Device.Send("Main menu:", bf);
    }
}
```

Run it:

```bash
$env:API_KEY = "123456:ABC..."   # PowerShell  (bash: export API_KEY=...)
dotnet run
```

Next steps: add forms in `Forms/`, controls (§7), DI (§12.3), hosting as a service (§17).

---
