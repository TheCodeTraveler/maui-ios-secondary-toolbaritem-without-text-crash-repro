# .NET MAUI: a secondary `ToolbarItem` without `Text` crashes on iOS and Mac Catalyst

Reported as [dotnet/maui#42503](https://github.com/dotnet/maui/issues/42503).

```csharp
page.ToolbarItems.Add(new ToolbarItem { IconImageSource = "dot.png", Order = ToolbarItemOrder.Secondary });
```

Showing that page throws `ArgumentNullException (Parameter 'title')` from `UIAction.Create` in `ToolbarItemExtensions.CreateSecondaryPlatformAction`. `Text` is `null` by default, and the icon makes no difference. An item whose `Text` is bound to a value that is still `null` does the same (checked locally on Mac Catalyst, not in CI). `Text = ""` avoids it.

## Run it

On a Mac with an iOS simulator:

```sh
dotnet run -f net11.0-ios
```

The app shows a start page, pushes a page with the item after 2 seconds, and ends.

All cases on a new simulator, as CI runs them:

```sh
dotnet build Repro.csproj -c Release -f net11.0-ios -r iossimulator-arm64 -p:TargetFrameworks=net11.0-ios && bash ci/run-ios.sh
```

## Results (.NET MAUI 11.0.20)

| The page with the item | iOS | Mac Catalyst |
| --- | --- | --- |
| Pushed in a `Shell` | **App ends** | **App ends** |
| Pushed in a `NavigationPage` | **App ends** | Exception, the page never appears |
| First page of a `Shell` | **App ends** | Exception, the page appears without its overflow button |
| First page of a `NavigationPage` | Exception, the page never appears | Exception, the page never appears |
| Control: item with `Text`, or a primary item without `Text` | No exception | No exception |
| Workaround: `Text = ""` | No exception | No exception |

In a `NavigationPage` push the exception comes out of `PushAsync`: uncaught, it ends the app on iOS, while on Mac Catalyst the app stays up without the page. In a `Shell` push it is thrown in a native callback, `WillShowViewController`.

On Android (API 36) and Windows, an item without `Text` throws nothing.

The same `Shell` and `NavigationPage` cases behave the same with .NET MAUI's `main` (`12.0.0-ci.main.26625.7`, commit `562b128`), checked on a Mac, not in CI.

CI run: https://github.com/TheCodeTraveler/maui-ios-secondary-toolbaritem-without-text-crash-repro/actions/runs/51913103218

Versions: .NET SDK 11.0.100, workload set 11.0.100.1, Microsoft.Maui.Controls 11.0.20, Xcode 27.2, iOS 27.2 simulator.
