# Troubleshooting and source paths

## 23. Gotchas / FAQ

| Symptom | Cause & fix |
|---|---|
| `BotBaseBuilderException` | Read `Errors` for all configuration failures. Supply a start form or factory and choose one receiving mode. |
| Webhook returns 401 | Match the configured secret against exactly one `X-Telegram-Bot-Api-Secret-Token` header before parsing the body. |
| Polling fails after webhook | Delete the registered webhook before polling. Set `deleteOnStop: true` for planned switches. |
| Session disappears after idle timeout | Check `SessionEnds` and its reason. Configure persistence for restoration or use `[KeepAlive]` for a form that must stay resident. |
| `QuickStart` or `WithAPIKey` missing | Use `BotBaseBuilder.Create(apiKey).WithStartForm<StartForm>().Build()` on .NET 10. |
| Button spins forever | Missing `await message.ConfirmAction()`. |
| Menu re-renders after a click | The default loop renders the active form even for a handled callback. Edit the existing message or guard `Render` with `if (message.IsAction && message.Handled) return;`. |
| `InvalidOperationException: Cannot navigate … from a modal dialog` | `NavigateTo` called inside a `ModalDialog`. Use `CloseForm()` first, or navigate from the parent. |
| Reply-keyboard button does nothing in `Action` | Reply keyboards send *text* — handle in `Load` via `message.Command`. |
| `CallbackDataTooLongException` | Serialized `CallbackData` > 64 bytes. Shorten `Method`/`Value`, store the payload server-side and pass an id. |
| `MessageTooLongException` | > 4096 chars. Split into multiple messages. |
| State not restored after restart | Form lacks `[SaveState]` fields / parameterless ctor / `[IgnoreState]` present / no state machine configured. |
| `InvalidServiceProviderConfiguration` | DI can't construct the form — register the missing service; use `WithServiceProvider<T>` and `NavigateTo<T>()`. |
| Update never reaches my loop | The loop's `ConfigureUpdateTypes()` doesn't include that `UpdateType` (Build copies it into `AllowedUpdates`). |
| `FormBase` not found | It's in namespace `TelegramBotBase.Form` (the README's `TelegramBotBase.Base` note is outdated). Controls live in `TelegramBotBase.Controls.Inline` / `.Hybrid`. |
| Navigation chain stops | Max 10 chained navigations per update (`ESettings.NavigationMaximum`). |
| `bot.Message` / `Device.MessageReceived` never fires | Both are declared but never raised by the library. Use a middleware step or custom message loop for inbound logging (§11). |

---

## 24. Where to look in the source

| Need | File |
|---|---|
| Builder API | `TelegramBotBase/Builder/BotBaseBuilder.cs` (+ `Builder/IBotBaseBuilder.cs`) |
| Webhooks | `TelegramBotBase/Base/WebhookReceiver.cs`, `Examples/BotAndWebApplication/BotStuff/TelegramWebhook.cs` |
| Session limits | `Sessions/SessionLimits.cs`, `SessionManagement/SessionEviction.cs`, `SessionManagement/SessionStates.cs`, `Interfaces/IDeviceStateMachine.cs` |
| Generated API | `TelegramBotBase.SourceGenerators/TelegramDeviceExtensionGenerator.cs`, `Sessions/Extensions.cs` |
| Bot root, events, settings | `TelegramBotBase/BotBase.cs`, `SessionManagement/SessionManager.cs` |
| Form lifecycle | `TelegramBotBase/Base/FormBase.cs`, `Form/AutoCleanForm.cs` |
| Message loop default | `TelegramBotBase/MessageLoops/FormBaseMessageLoop.cs`, `MinimalMessageLoop.cs`, `FullMessageLoop.cs`, `MiddlewareBaseMessageLoop.cs`, `Extensions/MiddlewareBaseMessageLoopExtensions.cs` |
| Chat/session API | `TelegramBotBase/Sessions/DeviceSession.cs`, `Interfaces/IDeviceSession.cs`, `Interfaces/IDeviceSessionMethods.cs` |
| Buttons | `Form/ButtonForm.cs`, `Form/ButtonBase.cs`, `Form/DynamicButton.cs`, `Form/TagButtonBase.cs`, `Form/WebAppButtonBase.cs`, `Form/CallbackData.cs`, `Controls/Hybrid/ButtonGrid.cs` |
| Data sources | `TelegramBotBase/DataSources/*`, `TelegramBotBase.Test/Tests/DataSources/*` |
| ActionManager | `TelegramBotBase.Extensions.ActionManager/Actions/*`, `Navigation/*` |
| Dialogs | `Form/ModalDialog.cs`, `PromptDialog.cs`, `ConfirmDialog.cs`, `AlertDialog.cs`, `ArrayPromptDialog.cs` |
| Navigation | `Form/Navigation/NavigationController.cs`, `DependencyInjection/Extensions.cs` |
| DI | `Factories/ServiceProviderFormFactory.cs`, `DependencyInjection/FormDiEscort.cs` |
| State | `States/JSONStateMachine.cs`, `XMLStateMachine.cs`, `Attributes/*` |
| Dispatchers | `TelegramBotBase/RequestDispatchers/*` |
| Groups | `Form/SplitterForm.cs`, `Form/GroupForm.cs` |
| Limits | `TelegramBotBase/Constants/Telegram.cs` |
| Markdown | `TelegramBotBase/Markdown/Generator.cs` |
| Worked examples | `Examples/*` (SystemCommandsBot, JoinHiderBot, DependencyInjection, EFCoreBot, AsyncFormUpdates, BotAndWebApplication, InlineAndReplyCombination, MiddlewareBaseBot, ModalDialogNavigation, FileWatcher) and `TelegramBotBase.Test/Tests/**` (one form per control) |
