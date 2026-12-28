# Groups and channels

## 13. Groups and channels

```csharp
// Route by chat type at the entry point
public class Start : SplitterForm
{
    public override async Task<bool> Open(MessageResult e)         // private chat
    { await NavigateTo(new Menu()); return true; }

    public override async Task<bool> OpenGroup(MessageResult e)    // Group (and Supergroup fallback)
    { await NavigateTo(new GroupManageForm()); return true; }

    public override Task<bool> OpenSupergroup(MessageResult e) => base.OpenSupergroup(e);
    public override Task<bool> OpenChannel(MessageResult e)   => base.OpenChannel(e);
}
```

`SplitterForm` precedence: `OpenChannel` → `OpenSupergroup` → `OpenGroup` → `Open` (return `false` to fall through).

```csharp
public class GroupManageForm : GroupForm
{
    public override async Task OnMemberChanges(MemberChangeEventArgs e)
    {
        if (e.Type != MessageType.NewChatMembers && e.Type != MessageType.LeftChatMember) return;
        await Device.DeleteMessage(e.Result.Message);          // "join/leave" hider
    }
    public override Task OnGroupChanged(GroupChangedEventArgs e) => Task.CompletedTask;
    public override Task OnMessage(MessageResult e)   => Task.CompletedTask;
    public override Task OnMessageEdit(MessageResult e) => Task.CompletedTask;
}
```

Moderation helpers: `Device.BanUser`, `Device.UnbanUser`, `Device.RestrictUser`, `Device.ChangeChatPermissions`,
`Device.GetChatUser`. `bot.BotRelationChanged` handles `MyChatMember` updates when a user blocks/unblocks the bot or the bot is added to a chat
when `ESettings.HandleRelationChanges` is enabled. Subscribe via `FullMessageLoop()` or a custom loop that includes `UpdateType.MyChatMember`.

---
