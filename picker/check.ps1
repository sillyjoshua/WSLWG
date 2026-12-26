$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework
[void][Reflection.Assembly]::LoadFile((Resolve-Path "$PSScriptRoot\..\WSLWG.exe").Path)
$names = [Picker]::Installed()
if (!$names) { throw 'No registered distro' }
$names
$picker = [Picker]::new()
$window = $picker.Window
$window.FindName('Distros').ItemsSource = $names
$window.FindName('Distros').SelectedIndex = 0
function Save-PickerView($file) {
    $view = $window.Content
    $view.Measure([Windows.Size]::new(416,[double]::PositiveInfinity))
    $view.Arrange([Windows.Rect]::new(0,0,416,$view.DesiredSize.Height))
    $view.UpdateLayout()
    $image = [Windows.Media.Imaging.RenderTargetBitmap]::new(416,[int]$view.ActualHeight,96,96,[Windows.Media.PixelFormats]::Pbgra32)
    $image.Render($view)
    $png = [Windows.Media.Imaging.PngBitmapEncoder]::new()
    $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($image))
    $stream = [IO.File]::Create("$PSScriptRoot\docs\$file.png")
    try { $png.Save($stream) } finally { $stream.Dispose() }
}
Save-PickerView 'picker'
$window.FindName('Xfce').IsChecked = $true
$window.FindName('Danger').RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
$window.FindName('Gnome').BeginAnimation([Windows.UIElement]::OpacityProperty,$null)
if ($window.FindName('Action').Text -ne 'Launch Xfce' -or $window.FindName('Gnome').Visibility -ne 'Visible') { throw 'Selection failed' }
Save-PickerView 'danger'
$window.Close()
