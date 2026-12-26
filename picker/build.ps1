$ErrorActionPreference = 'Stop'
$framework = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
Push-Location $PSScriptRoot
try {
    $arguments = @('/nologo','/target:winexe','/platform:x64','/optimize+','/out:..\WSLWG.exe',
        '/win32icon:..\Images\wsl.ico','/resource:Picker.xaml,Picker.xaml',
        '/resource:..\src\linux\init\desktop.sh,desktop.sh','/reference:System.Xaml.dll',
        "/reference:$framework\WPF\WindowsBase.dll","/reference:$framework\WPF\PresentationCore.dll",
        "/reference:$framework\WPF\PresentationFramework.dll",'Picker.cs')
    $compiler = Start-Process -FilePath "$framework\csc.exe" -ArgumentList $arguments -NoNewWindow -PassThru
    if (!$compiler.HasExited) {
        try {
            $compiler.PriorityClass = 'Idle'
            $compiler.ProcessorAffinity = [IntPtr]1
        } catch { if (!$compiler.HasExited) { throw } }
    }
    while (!$compiler.WaitForExit(50)) {
        $compiler.Refresh()
        if ($compiler.PrivateMemorySize64 -gt 512MB) {
            $compiler.Kill()
            throw 'Compiler exceeded 512 MB.'
        }
    }
    $compiler.WaitForExit()
    if ($compiler.ExitCode) { throw "Compiler exited with code $($compiler.ExitCode)" }
    Get-Item ..\WSLWG.exe | Select-Object FullName,Length
} finally { Pop-Location }
