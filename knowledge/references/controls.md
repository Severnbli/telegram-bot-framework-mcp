# Controls, data sources and views

## 7. Controls

Add controls inside `Init` (or the constructor) with `AddControl(c)`; the framework then drives
`Load`/`Action`/`Render` on them automatically and routes callback data prefixed `#c<id>_` to the right control.

Namespaces: **`TelegramBotBase.Controls.Inline`** (Label, ProgressBar, CalendarPicker, MonthPicker, ToggleButton,
MultiToggleButton, TreeView, TreeViewNode) and **`TelegramBotBase.Controls.Hybrid`** (ButtonGrid, TaggedButtonGrid,
CheckedButtonList, MultiView, ButtonRow).

### 7.1 ButtonGrid (the workhorse)

```csharp
private ButtonGrid _grid;

private void Init(object sender, InitEventArgs e)
{
    var bf = new ButtonForm();
    bf.AddButtonRow(new ButtonBase("Back", "back"), new ButtonBase("Switch", "switch"));
    bf.AddButtonRow(new ButtonBase("Item 1", "i1"), new ButtonBase("Item 2", "i2"));

    _grid = new ButtonGrid(bf)                    // or: new ButtonGrid { DataSource = { ButtonForm = bf } }
    {
        KeyboardType = EKeyboardType.InlineKeyBoard,   // default: ReplyKeyboard
        Title        = "Choose an option:",
        EnablePaging = true,
        EnableSearch = true,
        ResizeKeyboard = false,
        OneTimeKeyboard = false,
        MessageParseMode = ParseMode.Markdown
    };
    _grid.ButtonClicked += Grid_ButtonClicked;

    AddControl(_grid);
}

private async Task Grid_ButtonClicked(object sender, ButtonClickedEventArgs e)
{
    if (e.Button is null) return;
    if (e.Button.Value == "back") await NavigateTo(new Menu());
    else await Device.Send($"Clicked {e.Button.Text} ({e.Button.Value})");
}
```

Setting `_grid.KeyboardType` at runtime re-renders and toggles inline/reply.

### 7.2 Other controls (short recipes)

```csharp
// Label — a message you can update without tracking the id
var label = new Label("My test label"); AddControl(label);
label.Text = "*new text*";

// CalendarPicker
var picker = new CalendarPicker { Title = "Pick date" }; AddControl(picker);
DateTime d = picker.SelectedDate; var month = picker.VisibleMonth; var culture = picker.Culture;

// MonthPicker  (see eMonthPickerMode)
// TreeView
var tree = new TreeView();
var root = new TreeViewNode("Cars", "cars",
              new TreeViewNode("Porsche", "porsche",
                  new TreeViewNode("Website", "web", "https://porsche.com"),
                  new TreeViewNode("911", "911")),
              new TreeViewNode("BMW", "bmw"));
tree.Nodes.Add(root); AddControl(tree);
var sel = tree.SelectedNode; var vis = tree.VisibleNode;

// ToggleButton / MultiToggleButton
var tb = new ToggleButton { Checked = true }; tb.Toggled += (s,e) => { /* ((ToggleButton)s).Checked */ };
AddControl(tb);

// ProgressBar
var bar = new ProgressBar(0, 100, ProgressBar.EProgressStyle.squares) { Device = Device };
await bar.Render(message);  bar.Value = 42; await bar.Render(message);   // Render takes the current MessageResult

// CheckedButtonList — multi-select list, events ButtonClicked + CheckedChanged
// TaggedButtonGrid — buttons with tags (TagButtonBase), filterable
// MultiView — abstract control for switching "views" inside one form; override the view renderers
```

### 7.3 Writing your own control

```csharp
public class MyControl : ControlBase
{
    public string Title { get; set; } = "";
    private int? _messageId;

    public override void Init() { }                                  // wire up Device events
    public override Task Load(MessageResult r)  => Task.CompletedTask;
    public override async Task Action(MessageResult r, string? value = null)
    {
        await r.ConfirmAction();
        // `value` is set when the callback was routed as "#c<id>_<value>"
    }
    public override async Task Render(MessageResult r)
    {
        var bf = new ButtonForm(); bf.AddButtonRow(Title, "go");
        if (_messageId is null) _messageId = (await Device.Send(Title, bf)).MessageId;
        else await Device.Edit(_messageId.Value, Title, bf);
    }
    public override Task Hidden(bool formClose) => Task.CompletedTask;
    public override Task Cleanup() => Task.CompletedTask;            // form closed / control removed
}
```

`AddControl` assigns `Id` (`Controls.Count + 1`) and `Device` and calls `Init()`; `ControlId` is `"#c" + Id`.
`RemoveControl(c)` / `RemoveAllControls()` run `Cleanup()`.

### 7.4 More ButtonGrid options

| Property | Default | Purpose |
|---|---|---|
| `NavigationBarVisibility` | `always` | `auto` / `never` / `always` (`ENavigationBarVisibility`) for the paging bar |
| `HeadLayoutButtonRow` / `SubHeadLayoutButtonRow` | `null` | Fixed rows above the paged items (e.g. "Back") |
| `ConfirmationText` | `""` | Text used to confirm clicks |
| `DeletePreviousMessage` / `DeleteReplyMessage` | `true` | Reply-keyboard cleanup behaviour |
| `HideKeyboardOnCleanup` | `true` | Removes reply keyboard when the form closes |
| `CurrentPageIndex`, `SearchQuery`, `MessageId` | – | Runtime state |

### 7.5 Data sources (large / lazy lists)

`ButtonGrid.DataSource` is a `ButtonFormDataSource` (implicitly convertible from/to `ButtonForm`). Subclass it to page
through big or DB-backed lists without building the whole `ButtonForm`:

```csharp
public class CountryDataSource : ButtonFormDataSource
{
    private readonly List<string> _items;
    public CountryDataSource(List<string> items) => _items = items;

    public override int Count       => _items.Count;
    public override int ColumnCount => 1;
    public override int RowCount    => Count;

    public override ButtonRow ItemAt(int i) => Render(_items[i]);
    public override List<ButtonRow> ItemRange(int start, int count)
        => _items.Skip(start).Take(count).Select(Render).ToList();
    public override List<ButtonRow> AllItems() => _items.Select(Render).ToList();

    public override ButtonForm PickItems(int start, int count, string? filter = null) { /* filter + page */ }
    public override ButtonForm PickAllItems(string? filter = null) { /* … */ }
    public override int CalculateMax(string? filter = null) { /* count after filter */ }

    public override ButtonRow Render(object data) => new(new ButtonBase((string)data, (string)data));
}

_grid = new ButtonGrid { DataSource = new CountryDataSource(list), EnablePaging = true, EnableSearch = true };
```

Generic helper: `StaticDataSource<T>` (`IDataSource<T>`). Reference: `TelegramBotBase.Test/Tests/DataSources/*`.

### 7.6 MultiView (several "pages" in one control)

```csharp
public class Wizard : MultiView
{
    public override Task Action(MessageResult r, string? value = null)
    {
        if (r.RawData == "next") SelectedViewIndex++;   // setter triggers re-render
        if (r.RawData == "back") SelectedViewIndex--;
        return Task.CompletedTask;
    }

    public override async Task RenderView(RenderViewEventArgs e)
    {
        var bf = new ButtonForm();
        bf.AddButtonRow(new ButtonBase("Back", "back"), new ButtonBase("Next", "next"));
        await Device.Send($"Page {e.CurrentView + 1}", bf);
    }
}
```

`ForceRender()` redraws manually; previously sent view messages are deleted automatically.

### 7.7 Special button types

```csharp
new DynamicButton(() => $"Counter: {_count}", "inc");          // text evaluated on every render
new TagButtonBase("Apple", "apple", "fruit");                   // for TaggedButtonGrid filtering
new WebAppButtonBase("Open app", new WebAppInfo { Url = "https://my.app" }); // Telegram Mini App
```

---
