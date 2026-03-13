# Trux

![](trux.png)

A CLI that combines git worktrees with tmux sessions, inspired by [tmuxinator](https://github.com/tmuxinator/tmuxinator).

Trux lets you define project templates that spin up a git worktree on a new branch and launch a fully configured tmux session in one command. Each worktree gets its own isolated copy of the repo, so you can work on multiple features simultaneously without stashing or switching branches.

## Installation

```sh
gem install trux
```

Requires Ruby >= 3.1, git, and tmux.

Run `trux doctor` after installing to verify your setup.

## Quick Start

```sh
# Create a template
trux new myproject

# This opens your $EDITOR with a YAML template at ~/.config/trux/myproject.yml
# Configure your repo path, windows, and commands, then:

trux start myproject
```

## Template Format

Templates live in `~/.config/trux/` (or `$XDG_CONFIG_HOME/trux/`, or `$TRUX_CONFIG_DIR`).

```yaml
name: myproject
repo: ~/code/myproject
worktree_dir: ~/worktrees/myproject
branch_convention: "feature/<name>"

# Runs in each pane before other commands
# pre_window: source .env

windows:
  - editor:
      layout: main-vertical
      panes:
        - vim .
        - guard
  - server: bundle exec rails s
  - console: bundle exec rails c

# Runs after session is created
# on_start: echo "Ready to go!"
```

- **repo** - Path to the git repository (defaults to `.`)
- **worktree_dir** - Where worktrees are created (defaults to `~/worktrees/<name>`)
- **branch_convention** - Branch naming pattern; `<name>` is replaced with the session name
- **pre_window** - Command run in every pane before its main command
- **on_start** - Command run once after the session is created
- **windows** - List of tmux windows, each with a name and either a single command or multiple panes with an optional layout

## Commands

### `trux start NAME`

Creates a git worktree and launches a tmux session based on a template or flags.

```sh
trux start myfeature
trux start myfeature --branch custom-branch
trux start myfeature --no-attach    # start detached
```

**Flag-based mode** (no template needed):

```sh
trux start myfeature \
  --repo ~/code/myproject \
  --windows "editor:vim .|server:bundle exec rails s"
```

Options:
- `--branch` - Override the branch name
- `--repo` - Repository path (enables flag-based mode)
- `--worktree-dir` - Override worktree directory
- `--branch-convention` - Branch naming pattern
- `--windows` - Window spec: `name:cmd1,cmd2|name:cmd` (pipe-separated windows, comma-separated panes)
- `--pre-window` - Command to run in each pane first
- `--on-start` - Command to run after session creation
- `--no-attach` - Don't attach to the tmux session
- `--json` - Output JSON status

### `trux new NAME`

Creates a new template from the sample and opens it in `$EDITOR`. Also aliased as `trux edit NAME`.

### `trux list`

Lists available templates.

### `trux delete NAME`

Deletes a template (with confirmation).

### `trux sessions`

Lists active trux-managed tmux sessions with their branch and worktree path.

### `trux open NAME`

Attaches to an existing trux-managed tmux session.

### `trux doctor`

Checks that system dependencies (git, tmux, `$EDITOR`, `$SHELL`) are available.

### `trux version`

Displays the current version. Also available as `trux -v`.

## JSON Mode

Most commands accept a `--json` flag for machine-readable output, useful for integrating trux with other tools or AI agents.

## License

MIT
