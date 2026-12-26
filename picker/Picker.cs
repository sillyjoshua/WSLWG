using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Animation;

public sealed class Picker
{
    public readonly Window Window;
    readonly ComboBox distros;
    readonly RadioButton kde, xfce;
    readonly Button launch, refresh, gnome;
    readonly TextBlock status, action;
    bool busy;

    static Stream Resource(string name)
    {
        return typeof(Picker).Assembly.GetManifestResourceStream(name);
    }

    public Picker()
    {
        using (var view = Resource("Picker.xaml"))
            Window = (Window)XamlReader.Load(view);
        distros = (ComboBox)Window.FindName("Distros");
        kde = (RadioButton)Window.FindName("Kde");
        xfce = (RadioButton)Window.FindName("Xfce");
        launch = Button("Launch");
        refresh = Button("Refresh");
        gnome = Button("Gnome");
        status = (TextBlock)Window.FindName("Status");
        action = (TextBlock)Window.FindName("Action");
        Button("CloseApp").Click += delegate { Window.Close(); };
        Button("Minimize").Click += delegate { Window.WindowState = WindowState.Minimized; };
        ((DockPanel)Window.FindName("Bar")).MouseLeftButtonDown += delegate { Window.DragMove(); };
        kde.Checked += delegate { action.Text = "Launch KDE Plasma"; };
        xfce.Checked += delegate { action.Text = "Launch Xfce"; };
        Button("Danger").Click += delegate {
            bool expand = gnome.Visibility != Visibility.Visible;
            gnome.Visibility = expand ? Visibility.Visible : Visibility.Collapsed;
            ((FrameworkElement)Window.FindName("Chevron")).LayoutTransform = new RotateTransform(expand ? 180 : 0);
            if (expand && SystemParameters.ClientAreaAnimation)
                gnome.BeginAnimation(UIElement.OpacityProperty, new DoubleAnimation(0,1,TimeSpan.FromMilliseconds(160)));
        };
        refresh.Click += delegate { Refresh(); };
        launch.Click += delegate { Start(kde.IsChecked == true ? "kde" : "xfce"); };
        gnome.Click += delegate { Start("gnome"); };
        Window.Loaded += delegate { Refresh(); };
    }

    Button Button(string name) { return (Button)Window.FindName(name); }

    void State(bool running, string message)
    {
        busy = running;
        distros.IsEnabled = refresh.IsEnabled = kde.IsEnabled = xfce.IsEnabled = !busy;
        launch.IsEnabled = gnome.IsEnabled = !busy && distros.SelectedIndex >= 0;
        status.Text = message;
        status.Visibility = message.Length == 0 ? Visibility.Collapsed : Visibility.Visible;
    }

    static ProcessStartInfo Wsl(string args)
    {
        return new ProcessStartInfo(Path.Combine(Environment.SystemDirectory, "wsl.exe"), args) {
            UseShellExecute = false, WorkingDirectory = Environment.SystemDirectory
        };
    }

    public static string[] Installed()
    {
        var info = Wsl("--list --quiet");
        info.RedirectStandardOutput = info.CreateNoWindow = true;
        info.StandardOutputEncoding = Encoding.Unicode;
        using (var process = Process.Start(info))
        {
            string output = process.StandardOutput.ReadToEnd();
            process.WaitForExit();
            if (process.ExitCode != 0) throw new Exception("Check wsl --list in PowerShell.");
            return output.Split(new[] {'\n','\r'}, StringSplitOptions.RemoveEmptyEntries)
                .Select(s => s.Trim()).Where(s => s.Length > 0).ToArray();
        }
    }

    async void Refresh()
    {
        State(true, "Finding distributions...");
        var previous = distros.SelectedItem;
        try
        {
            var names = await Task.Run(() => Installed());
            distros.ItemsSource = names;
            distros.SelectedItem = previous;
            if (distros.SelectedIndex < 0 && names.Length != 0) distros.SelectedIndex = 0;
            State(false, names.Length == 0 ? "Install a WSL 2 distribution, then refresh." : "");
        }
        catch (Exception error) { distros.ItemsSource = null; State(false, error.Message); }
    }

    public static ProcessStartInfo Command(string name, string desktop)
    {
        if (String.IsNullOrWhiteSpace(name) || name.IndexOf('"') >= 0 ||
            !new[] {"kde","xfce","gnome"}.Contains(desktop)) throw new ArgumentException("Invalid selection.");
        string encoded;
        using (var script = Resource("desktop.sh"))
        using (var buffer = new MemoryStream())
        {
            script.CopyTo(buffer);
            encoded = Convert.ToBase64String(buffer.ToArray());
        }
        // Pass the bundled script as an argument so the terminal stays available for sudo.
        string distro = name.Contains(" ") ? "\"" + name + "\"" : name;
        return Wsl("-d " + distro + " --cd ~ --exec /bin/sh -c \"exec /bin/sh -c \\\"$(echo "
            + encoded + " | base64 -d)\\\" wslwg " + desktop + "\"");
    }

    async void Start(string desktop)
    {
        if (busy || distros.SelectedItem == null) return;
        State(true, "Check the terminal for setup prompts.");
        try
        {
            var info = Command((string)distros.SelectedItem, desktop);
            int code = await Task.Run(() => {
                using (var process = Process.Start(info)) {
                    process.WaitForExit();
                    return process.ExitCode;
                }
            });
            State(false, code == 0 ? "" : code == 125 ?
                "Setup skipped or unavailable. Check WSLg and the desktop packages." :
                "Launch failed. Check that this distro uses WSL 2 and has a regular user.");
        }
        catch (Exception error) { State(false, error.Message); }
    }

    [STAThread]
    public static void Main() { new Application().Run(new Picker().Window); }
}
