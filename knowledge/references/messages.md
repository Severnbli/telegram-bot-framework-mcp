# Sending messages, buttons and callback data

## 5. Talking to the user — `IDeviceSession` (`Device`)

Available inside every form as `this.Device`.

```csharp
await Device.Send("plain text");
await Device.Send("with buttons", buttonForm);
await Device.Send("reply", replyTo: message.MessageId);
await Device.Send("silent", disableNotification: true);
await Device.Send("html", parseMode: ParseMode.Html);
await Device.Send("raw", markdownV2AutoEscape: false);   // default true for MarkdownV2

var m = await Device.Send("I will edit this later", bf);
await Device.Edit(m.MessageId, "edited text", bf);
await Device.Edit(m);                                    // edit keeping its text
await Device.EditReplyMarkup(m.MessageId, newBf);        // change only buttons
await Device.DeleteMessage(m);
await Device.HideReplyKeyboard();
await Device.SetAction(ChatAction.Typing);
await Device.SendPhoto(file, "caption", bf);
await Device.SendVideo(url); await Device.SendLocalVideo(path);
await Device.SendDocument(InputFile.FromStream(stream, "report.bin"), "caption");
await Device.SendTextFile("report.txt", contents);
await Device.BanUser(userId); await Device.RestrictUser(userId, perms);
await Device.GetChatUser(userId);
```

Useful properties: `DeviceId`, `ChatTitle`, `GetChatTitle()`, `LastMessage`, `LastMessageId`,
`IsGroup`, `IsChannel`, `ActiveForm`, `PreviousForm`, `LastAction`.

Escape hatches to raw Telegram.Bot:

```csharp
using Telegram.Bot;
using TelegramBotBase;
using TelegramBotBase.Sessions;

// Inside a form
var me = await Device.Dispatch(c => c.GetMe());
await Device.Dispatch(c => c.SendChatAction(Device.DeviceId, ChatAction.Typing));
await Device.SendChatAction(ChatAction.Typing);
```

The package analyzer generates extensions in `TelegramBotBase`. Eligible chat methods use `Device.DeviceId` for `chatId`, and eligible user methods use it for `userId`. Bot-wide methods extend `IRequestDispatcher`, for example `await Device.Dispatcher.GetMe()`. For a different user, supply the target explicitly through `Device.Dispatch`. Polling, downloads and bot lifecycle calls are excluded. `Device.Raw(...)` and `FormBase.API` access the client directly and bypass dispatcher limits and retries.

**Limits enforced by the library** (`TelegramBotBase.Constants.Telegram`): message text `4096`
(→ `MessageTooLongException`), callback data `64` bytes (→ `CallbackDataTooLongException`),
inline keyboard 13×8, reply keyboard 25×12.

---

## 6. Buttons and callback data

### 6.1 `ButtonForm` = a grid of buttons

```csharp
var bf = new ButtonForm();
bf.AddButtonRow("One", "v1");                                  // shorthand
bf.AddButtonRow(new ButtonBase("Two", "v2"), new ButtonBase("Three", "v3"));
bf.AddSplitted(items.Select(i => new ButtonBase(i.Title, i.Id.ToString())), 2);
bf.AddButtonRow(new ButtonBase("Docs", "docs", "https://…"));  // URL button (no callback)
await Device.Send("Menu", bf);
```

`ButtonForm` implicitly converts to `InlineKeyboardMarkup` **and** `ReplyKeyboardMarkup`.
Other members: `Rows`, `Cols`, `Count`, `GetRange(start,count)`, `FilterDuplicate(filter, byRow)`, `Duplicate()`,
`GetButtonByValue(v)`, `FindRow(text)`, `Markup`.

### 6.2 Reading a click in `Action`

```csharp
public override async Task Action(MessageResult message)
{
    if (message.Handled) return;

    await message.ConfirmAction();                 // ALWAYS answer the callback query
    // await message.ConfirmAction("Saved", showAlert: true);

    var call = message.GetData<CallbackData>();    // null if raw string was used
    if (call is null)
    {
        // raw value style:
        switch (message.RawData) { case "back": await NavigateTo(new Menu()); break; }
        return;
    }

    message.Handled = true;                        // stop further action handlers
    switch (call.Value) { /* … */ }
}
```

Two button-value styles:
* **Raw string** — `new ButtonBase("Back", "back")` → read `message.RawData`.
* **Structured** — `new CallbackData("method", "value").Serialize()` or `CallbackData.Create("m","v")`
  → read `message.GetData<CallbackData>()` (`.Method`, `.Value`). Required by the ActionManager extension.
  `CallbackData` has an implicit `string` conversion, so `new ButtonBase("x", CallbackData.Create("m","v"))` works.

> **Always** call `message.ConfirmAction()` for callback queries, otherwise the user's client shows a spinning
> clock forever. Set `message.Handled = true` after consuming the action. The default loop still calls `Render` when the form stays active. Guard duplicate sends there or edit the existing message.

### 6.3 Inline vs Reply keyboards

Reply keyboards are handled as *text messages*, so they arrive in `Load` (as `message.Command`), not in `Action`.
Inline keyboards arrive as callback queries in `Action`. To use both at once, use two `ButtonGrid` controls with
different `KeyboardType` — see `Examples/InlineAndReplyCombination`.

---
