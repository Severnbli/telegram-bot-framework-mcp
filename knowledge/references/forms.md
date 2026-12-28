# Form lifecycle, input and attachments

## 4. Forms — the heart of the framework

`FormBase` lives in namespace **`TelegramBotBase.Form`** (the file is `Base/FormBase.cs`, but the namespace is `.Form`).

### 4.1 Overridable lifecycle members

| Member | Fires when | Typical use |
|---|---|---|
| `event Init` (`InitEventArgs`) | form instance initialised (once, before first open) | **create & `AddControl()` controls here** |
| `event Opened` | navigation lands on this form | one-off welcome message |
| `event Closed` | form is left/disposed | cleanup, delete leftover messages |
| `PreLoad(MessageResult)` | before `Load`, on every update | `AutoCleanForm` message cleanup happens here |
| `LoadControls` / `ActionControls` / `RenderControls` | framework-internal: fan-out to controls | don't override |
| `Load(MessageResult)` | every incoming message/action in this context | read input, mutate form state |
| `Edited(MessageResult)` | message was edited | moderation bots |
| `Action(MessageResult)` | button/callback click not handled by a control | menu dispatch |
| `SentData(DataResult)` | photo/audio/video/document/contact/location received | file handling |
| `Render(MessageResult)` | end of the cycle | send/edit the UI |
| `ReturnFromModal(ModalDialog)` | a modal child closed | react to dialog result |

**`Load` vs `Render`:** `Load` decides *state*, `Render` draws *output* from that state. This split is the idiomatic
pattern for wizards/forms (see §4.4).

### 4.2 Minimal form

```csharp
using TelegramBotBase.Base;   // MessageResult, DataResult, ControlBase
using TelegramBotBase.Form;   // FormBase, ButtonForm, ButtonBase, AutoCleanForm

public class StartForm : FormBase
{
    public StartForm()
    {
        Init   += (s, e) => Task.CompletedTask;   // AsyncEventHandler<InitEventArgs>
        Opened += async (s, e) => await Device.Send("Hello world!");
    }

    public override async Task Load(MessageResult message)
    {
        switch (message.Command)          // raw text of the message
        {
            case "hi":
            case "hello":
                await Device.Send("Hello you there!");
                break;
            case "maybe":
                await Device.Send("Maybe what?", replyTo: message.MessageId);
                break;
        }
    }

    public override async Task Render(MessageResult message)
    {
        var bf = new ButtonForm();
        bf.AddButtonRow(new ButtonBase("Open details", "details"));
        bf.AddButtonRow(new ButtonBase("Google", "google", "https://google.com")); // URL button
        await Device.Send("Pick something", bf);
    }
}
```

### 4.3 `AutoCleanForm` — the form you should usually derive from

Deletes the bot's previous messages so menus don't pile up.

```csharp
public class Menu : AutoCleanForm
{
    public Menu()
    {
        DeleteMode = EDeleteMode.OnLeavingForm;  // None | OnEveryCall (default) | OnLeavingForm
        DeleteSide = EDeleteSide.BotOnly;        // BotOnly | Both | UserOnly
    }
}
```

It tracks sent (and optionally received) message ids in a `[SaveState] public List<int> OldMessages`, and exposes
`AddMessage(int|Message)` / `LeaveMessage(int)`.

> **Caveat:** received messages are tracked via `Device.MessageReceived`, which the library never raises (§11). So
> `Both` tracks bot messages and `UserOnly` tracks neither side automatically. Add `AddMessage(message.MessageId)` in `Load`
> if you really want the user's message cleaned up too.

### 4.4 Multi-step input in one form (the canonical wizard)

```csharp
public class RegistrationForm : AutoCleanForm
{
    [SaveState] public string? Firstname { get; set; }
    [SaveState] public string? Lastname  { get; set; }
    [SaveState] public string? EMail     { get; set; }

    public override Task Load(MessageResult message)
    {
        if (string.IsNullOrWhiteSpace(message.MessageText)) return Task.CompletedTask;

        if (Firstname is null) { Firstname = message.MessageText; return Task.CompletedTask; }
        if (Lastname  is null) { Lastname  = message.MessageText; return Task.CompletedTask; }
        if (EMail     is null) { EMail     = message.MessageText; return Task.CompletedTask; }

        return Task.CompletedTask;
    }

    public override async Task Render(MessageResult message)
    {
        if (Firstname is null) { await Device.Send("Please send your firstname:"); return; }
        if (Lastname  is null) { await Device.Send("Please send your lastname:");  return; }
        if (EMail     is null) { await Device.Send("Please send your email:");     return; }

        var bf = new ButtonForm();
        bf.AddButtonRow(new ButtonBase("Back", "back"));
        await Device.Send($"Name: {Firstname} {Lastname}\nMail: {EMail}", bf);
    }

    public override async Task Action(MessageResult message)
    {
        await message.ConfirmAction();
        if (message.RawData == "back")
            await NavigateTo(new Menu());
    }
}
```

### 4.5 Handling attachments

```csharp
public override async Task SentData(DataResult data)
{
    switch (data.Type)
    {
        case MessageType.Contact:
            await Device.Send($"Phone: {data.Contact.PhoneNumber}", replyTo: data.MessageId);
            break;
        case MessageType.Photo:
            var photo = InputFile.FromString(data.Photos.Last().FileId);
            await Device.SendPhoto(photo, "Your image");
            break;
        case MessageType.Document:
            await data.DownloadDocument("/tmp/upload.bin");   // or DownloadRawDocument() / DownloadRawTextDocument()
            break;
        case MessageType.Location:
            await Device.Send($"Lat {data.Location.Latitude}, Lng {data.Location.Longitude}");
            break;
    }
}
```

Convenience helpers on the session: `Device.RequestContact(...)`, `Device.RequestLocation(...)`.

---
