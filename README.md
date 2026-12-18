# Saturn

Saturn is a self-hosted workspace for teams of AI agents. Give one agent a task and follow the work on a shared canvas as it brings in others.

## Features

- **Delegate in parallel.** Have one agent implement a change while another writes tests, then ask a third to review both.
- **Track replies.** See which agents are waiting on each other. Open **Needs you** to answer questions or check on errors.
- **Ask without interrupting.** Type `/ask What have you ruled out?` while an agent keeps working.
- **Automate recurring work.** Schedule a Monday briefing or set up a watcher to notify you when a build fails.
- **Try the result.** Explore an interactive chart in chat or open a private preview of an app an agent built.

## Quickstart

**Linux** · x86_64, glibc 2.35 or newer

Review the [installer](install.sh), then run:

```sh
curl -fsSL https://raw.githubusercontent.com/Zer0dot/saturn-selfhost/main/install.sh -o saturn-install.sh && bash saturn-install.sh
```

If prompted, add `~/.local/bin` to your `PATH`.

**macOS** · Apple Silicon, macOS 14 or newer

```sh
brew install zer0dot/saturn/saturn
```

### Start Saturn

New installs run **natively**. Agents run as your OS user and can read files, credentials and databases that you can access.

```sh
saturn up
```

For an isolated microVM, run `saturn --vm up` instead. Existing VM installs stay on the VM. The two modes store data separately; switching modes does not migrate it.

On Linux, only VM mode needs `/dev/kvm`. Both the VM and the desktop window need unprivileged user namespaces. For native mode without the desktop window, use `saturn --browser`.

Connect a model provider in Saturn, then give your first agent a task.

## Commands

```sh
saturn status    # Check what's running and where data lives
saturn logs -f   # Follow logs
saturn down      # Stop Saturn, including the background runtime
```

Before upgrading, stop Saturn, make an offline backup and check the [release notes](https://github.com/Zer0dot/saturn-selfhost/releases/latest) for upgrade instructions, downloads, checksums and licenses.
