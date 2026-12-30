# Saturn has moved

Saturn now lives at **https://github.com/Zer0dot/saturn**. This repository is no longer updated.

## Install

Linux x86_64, or macOS 14+ on Apple Silicon:

```sh
curl -fsSL https://raw.githubusercontent.com/Zer0dot/saturn/main/selfhost/package/install.sh | bash
~/.local/bin/saturn up
```

See the [self-hosting guide](https://github.com/Zer0dot/saturn/blob/main/selfhost/README.md) for requirements and options.

## If you already have Saturn

Installs from this repository (0.3.8 and older) look for updates only here. They keep working, but `saturn update` never offers anything newer than 0.3.8. To get updates again:

1. Run `saturn down`.
2. Run the install command above, with the same `SATURN_INSTALL_DIR` if you set one.
3. If you use the VM (`saturn --vm up`), run `saturn update` to fetch its new image.
4. Run `saturn up`.

The installer replaces only the program. Your canvases (`~/.saturn`, or your `SATURN_HOME`) and saved keys stay.

If you installed with Homebrew, also run `brew uninstall saturn` afterwards.

## Old releases

[Releases up to 0.3.8](https://github.com/Zer0dot/saturn-selfhost/releases) stay available for download but get no fixes.
