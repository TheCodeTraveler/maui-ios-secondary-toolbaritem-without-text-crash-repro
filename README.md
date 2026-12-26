# .NET MAUI: a secondary `ToolbarItem` without `Text` crashes on iOS and Mac Catalyst

```csharp
page.ToolbarItems.Add(new ToolbarItem { IconImageSource = "dot.png", Order = ToolbarItemOrder.Secondary });
```

Showing that page throws `ArgumentNullException (Parameter 'title')` from `UIAction.Create`. The icon makes no difference.

## Run it

On a Mac with an iOS simulator:

```sh
dotnet build -t:Run -f net11.0-ios -p:TargetFrameworks=net11.0-ios
```
