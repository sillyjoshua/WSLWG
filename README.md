# WSLWG

## Desktop picker

Double-click **WSLWG.exe** to use the picker with an existing WSL 2 and WSLg
installation. The executable includes the Linux launcher and works outside
the checkout. Pick a registered distribution, choose KDE Plasma (default)
or Xfce, then click Launch. Danger Zone opens a separate GNOME Flashback
option for the traditional GNOME X11 desktop.

![WSLWG desktop picker](picker/docs/picker.png)

On Ubuntu and Debian, approve package installation in the terminal if
needed. Other distros need the selected X11 desktop, Xephyr, xauth,
xdpyinfo and dbus-run-session installed manually. Use a regular Linux
user. Log out of the desktop to finish the session.

Run `powershell.exe -NoProfile -File .\picker\build.ps1` from the checkout
to rebuild the standalone x64 picker using the .NET Framework compiler.
Run `powershell.exe -NoProfile -STA -File .\picker\check.ps1` to check
distro discovery and render the two picker views.

## WSL integration

The picker leaves Microsoft's WSL installation unchanged. The modified
WSL client requests KDE Plasma on interactive launches and after account
setup on modern `wsl --install` launches.

For automatic desktop launches, [build and install this fork](doc/docs/dev-loop.md)
including the client, service and Linux init. The Microsoft releases linked
below retain their usual shell behavior. In this fork, use `wsl --shell`
for a terminal. Commands, redirected streams, explicit users, root sessions,
WSL 1 and systems without WSLg keep shell access. Legacy Store launchers
control their own initial launch. To run the launcher checks in WSLg, use
`sh test/linux/desktop.sh`.

## Upstream WSL documentation

<p align="center">
  <img src="./Images/Square44x44Logo.targetsize-256.png" alt="WSL logo"/>
</p>

[Learn more about WSL](https://aka.ms/wsldocs) | [Downloads & Release notes](https://github.com/microsoft/WSL/releases) | [Contributing to WSL](./CONTRIBUTING.md)

## About

Windows Subsystem for Linux (WSL) is a powerful way for you to run your Linux command-line tools, utilities and applications, all unmodified and directly on Windows without the overhead of a traditional virtual machine or dual boot setup.

You can install WSL right away by running this command inside of your Windows command line:

```powershell
wsl --install
```

You can learn more about [best practices for setup](https://learn.microsoft.com/windows/wsl/setup/environment), [overviews of WSL](https://learn.microsoft.com/windows/wsl/about) and more at our [WSL documentation page](https://learn.microsoft.com/windows/wsl/).

## Related repositories

WSL also has related open source repositories:

- [microsoft/WSL2-Linux-Kernel](https://github.com/microsoft/WSL2-Linux-Kernel) - The Linux kernel shipped with WSL
- [microsoft/WSLg](https://github.com/microsoft/wslg) - Support for Linux GUI apps in WSL
- [microsoftdocs/wsl](https://github.com/microsoftdocs/wsl) - WSL documentation at aka.ms/wsldocs

## Contributing

This project welcomes contributions of all types, including coding features / bug fixes, documentation fixes, design proposals and more. 

We ask that before you start working on a contribution, please read our [Contributor's Guide](./CONTRIBUTING.md).

For guidance on developing for WSL, please read the [developer docs](./doc/docs/dev-loop.md) for instructions on how to build WSL from source and details on its architecture.

## Code of Conduct

This project has adopted the [Microsoft Open Source Code of Conduct](./CODE_OF_CONDUCT.md)

## Trademarks

This project may contain trademarks or logos for projects, products, or services. Authorized use of Microsoft trademarks or logos is subject to and must follow [Microsoft’s Trademark & Brand Guidelines](https://www.microsoft.com/legal/intellectualproperty/trademarks). Use of Microsoft trademarks or logos in modified versions of this project must not cause confusion or imply Microsoft sponsorship. Any use of third-party trademarks or logos are subject to those third-party’s policies.

## Privacy and telemetry

The application logs basic diagnostic data (telemetry). For more information on privacy and what we collect, see our [data and privacy documentation](DATA_AND_PRIVACY.md).

The software may collect information about you and your use of the software and send it to Microsoft. Microsoft may use this information to provide services and improve our products and services. You may turn off the telemetry as described in the repository. There are also some features in the software that may enable you and Microsoft to collect data from users of your applications. If you use these features, you must comply with applicable law, including providing appropriate notices to users of your applications together with a copy of Microsoft’s privacy statement. Our privacy statement is located at https://go.microsoft.com/fwlink/?LinkID=824704. You can learn more about data collection and use in the help documentation and our privacy statement. Your use of the software operates as your consent to these practices.

## Note on localization

All key CLI texts in WSL are localized, but some detailed error outputs are not fully localized. Specifically in `wslc.exe` we make use of lower level open source libraries that do not have full localization. We've kept these unlocalized strings in the error output to provide richer failure context so that end users can more easily resolve issues. 
