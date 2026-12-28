# Text formatting and localization

## 19. Text formatting helpers

`TelegramBotBase.Markdown.Generator` (static, `OutputMode` switchable between Markdown and Html):

```csharp
using TelegramBotBase.Markdown;

$"{("Title".Bold())}\n{("sub".Italic())}\n{("no".Strikesthrough())}\n"
"https://example.com".Link("Example", "tooltip")
userId.MentionUser("John")
text.MarkdownV2Escape();       // automatic when parseMode == MarkdownV2 unless markdownV2AutoEscape:false
```

---

## 20. Localizations

`UseEnglish/German/Persian/Russian/Ukrainian/Belarusian/UseLanguage(Localization)` controls the labels of built-in
controls (ButtonGrid paging/search labels, PromptDialog back button, …).

```csharp
public class Italian : Localization
{
    public Italian()
    {
        Values = new()
        {
            ["ButtonGrid_Title"]      = "Menu",
            ["ButtonGrid_NextPage"]   = "Avanti",
            ["ButtonGrid_PreviousPage"]="Indietro",
            ["ButtonGrid_SearchFeature"] = "Cerca",
            ["ButtonGrid_CurrentPage"]   = "Pagina",
            ["ButtonGrid_NoItems"]       = "Nessun elemento",
            ["PromptDialog_Back"]        = "Annulla",
        };
    }
}
// .UseLanguage(new Italian())   — or set Default.Language directly
```

---
