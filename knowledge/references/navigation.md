# Dialogs, modal forms and navigation

## 8. Built-in dialogs

All in `TelegramBotBase.Form`. `PromptDialog`, `ConfirmDialog`, `AlertDialog` derive from `ModalDialog` and are
`[IgnoreState]`.

```csharp
// Prompt: ask for one text value
var pd = new PromptDialog("Please tell me your name?") { ShowBackButton = true, BackLabel = "Cancel" };
pd.Completed += async (s, en) => await Device.Send("Hello " + pd.Value);   // en.Value, en.Tag
await OpenModal(pd);        // modal: parent form stays alive

// Confirm: several buttons
var cd = new ConfirmDialog("Please confirm", new ButtonBase("Ok","ok"), new ButtonBase("Cancel","cancel"));
cd.AutoCloseOnClick = true;
cd.ButtonClicked += async (s, en) =>
{
    // IMPORTANT: after the dialog has closed, navigate from the dialog instance, not the (possibly disposed) parent
    await cd.NavigateTo(new NextForm());
};
await NavigateTo(cd);       // non-modal: this form is disposed

// Alert: one button
var ad = new AlertDialog("Saved!", "Ok");
ad.ButtonClicked += async (s, en) => await NavigateTo(new Menu());
await NavigateTo(ad);

// ArrayPromptDialog: a prompt that is a grid of buttons (not modal)
var ap = new ArrayPromptDialog("Pick one", new[] { new ButtonBase("A","a"), new ButtonBase("B","b") });
ap.ButtonClicked += ...; await NavigateTo(ap);
```

### 8.1 Modal vs non-modal — the rule that trips people up

* `OpenModal(modalDialog)` → parent form **stays alive**; controls get `Hidden(false)`; the dialog's `Closed`
  event restores the parent; `ReturnFromModal` is called on the parent.
* `NavigateTo(dialog)` → parent form is **closed and disposed**. Any continuation must run from the dialog's own
  context (`pd.Device.Send(...)`, `pd.NavigateTo(...)`).
* Calling `NavigateTo` **from inside a modal dialog throws** `InvalidOperationException`
  ("Cannot navigate to another form from a modal dialog"). Close it first with `CloseForm()`.
* `ModalDialog.IsDisplayedAsModal` is true when `ParentForm != null`.

Study `Examples/ModalDialogNavigation` (Version1–Version4) — it demonstrates exactly these four scenarios.

---

## 9. Navigation

### 9.1 Cross navigation (default)

```csharp
await NavigateTo(new DetailsForm(id));                 // constructor receives id
await NavigateTo(form, arg1, arg2);                   // extra arguments go to Init
```

`NavigateTo` sets `session.FormSwitched = true`, closes the current form (controls `Hidden(true)` → `Cleanup()` →
`Closed` → `DisposeAsync`), then fires `Init` + `Opened` on the target. The message loop then re-runs for the new
form — up to `ESettings.NavigationMaximum` (default 10) chained navigations per update.

Override `NavigateTo` to pass state forward automatically:

```csharp
public override Task NavigateTo(FormBase newForm, params object[] args)
{
    if (newForm is MultipleChoiceForm m) m.UserDetails = UserDetails;
    return base.NavigateTo(newForm, args);
}
```

### 9.2 Stack navigation — `NavigationController`

For "Android back button" flows (`TelegramBotBase.Form.Navigation`).

```csharp
var nc = new NavigationController(this);      // 'this' = root form you can return to
await NavigateTo(nc);
await nc.PushAsync(new Form1());

// inside a pushed form:
await NavigationController.PushAsync(next);
await NavigationController.PushAndReplaceAsync(next);   // pop current, then push
await NavigationController.PopAsync();
await NavigationController.PopToRootAsync();
```

`ForceCleanupOnLastPop = true` (default) auto-swaps the controller back to the root form when the stack shrinks to 1.
`NavigationController` is itself a `FormBase` and implements `IStateForm` (`[SaveState] History`, `Index`), so stacks
survive restarts — but only for forms with a **parameterless constructor**.

---
