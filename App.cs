namespace Repro;

public static class MauiProgram
{
	public static MauiApp CreateMauiApp()
	{
		// First-chance, because on some paths the exception is caught and the app stays up with a broken page
		AppDomain.CurrentDomain.FirstChanceException += (_, e) =>
		{
			if (e.Exception is ArgumentNullException)
			{
				ReproLog.Write($"FIRSTCHANCE {e.Exception.GetType().FullName}: {e.Exception.Message}{Environment.NewLine}{Environment.StackTrace}");
			}
		};

		return MauiApp.CreateBuilder().UseMauiApp<App>().Build();
	}
}

public class App : Application
{
	// CI picks the case; a plain run shows the bug
	public static string Case { get; set; } = Environment.GetEnvironmentVariable("REPRO_CASE") ?? "navigation-icon-no-text";

	protected override Window CreateWindow(IActivationState? activationState) => new(CreateRootPage(Case));

	// "shell-icon-no-text" pushes the page, as apps usually reach it; "shell-icon-no-text-at-start" shows it first
	static Page CreateRootPage(string reproCase)
	{
		var isAtStart = reproCase.EndsWith("-at-start", StringComparison.Ordinal);
		var (host, itemKind) = (isAtStart ? reproCase[..^9] : reproCase).Split('-', 2) is [var first, var rest]
			? (first, rest)
			: throw new ArgumentException($"Unknown case: {reproCase}");

		var itemPage = new ContentPage { Title = "Item", Content = new Label { Text = reproCase, Margin = 20 } };
		itemPage.ToolbarItems.Add(CreateItem(itemKind));
		itemPage.Loaded += async (_, _) =>
		{
			ReproLog.Write($"case={reproCase} LOADED");
			await Task.Delay(TimeSpan.FromSeconds(5));
			ReproLog.Write($"case={reproCase} ALIVE after 5 s");
		};

		var firstPage = isAtStart ? itemPage : new ContentPage { Title = "Start", Content = new Label { Text = reproCase, Margin = 20 } };
		Page root = host switch
		{
			"navigation" => new NavigationPage(firstPage),
			"shell" => new Shell { Items = { new ShellContent { Content = firstPage } } },
			_ => throw new ArgumentException($"Unknown case: {reproCase}")
		};

		if (!isAtStart)
		{
			firstPage.Loaded += async (_, _) =>
			{
				await Task.Delay(TimeSpan.FromSeconds(2));
				ReproLog.Write($"case={reproCase} PUSH");
				await firstPage.Navigation.PushAsync(itemPage);
			};
		}

		return root;
	}

	static ToolbarItem CreateItem(string itemKind) => itemKind switch
	{
		"icon-no-text" => new ToolbarItem { IconImageSource = "dot.png", Order = ToolbarItemOrder.Secondary },
		"no-icon-no-text" => new ToolbarItem { Order = ToolbarItemOrder.Secondary },
		"with-text" => new ToolbarItem { Text = "Settings", IconImageSource = "dot.png", Order = ToolbarItemOrder.Secondary },
		"empty-text" => new ToolbarItem { Text = "", IconImageSource = "dot.png", Order = ToolbarItemOrder.Secondary },
		"primary-no-text" => new ToolbarItem { IconImageSource = "dot.png" },
		_ => throw new ArgumentException($"Unknown item: {itemKind}")
	};
}

public static class ReproLog
{
	public static void Write(string message)
	{
		var line = $"TOOLBARREPRO {message}";
#if ANDROID
		Android.Util.Log.Info("TOOLBARREPRO", line);
#else
		Console.WriteLine(line);
#endif
		// A Windows app has no console, so CI reads a file
		if (Environment.GetEnvironmentVariable("REPRO_LOG") is string path)
		{
			File.AppendAllText(path, line + Environment.NewLine);
		}
	}
}
