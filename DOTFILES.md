# Dotfiles

The configuration every machine of mine shares. `README.md` is the profile page;
this file is the manual.

| Folder | What it is | Lands in |
| --- | --- | --- |
| `nvim/` | One `init.lua` for Neovim 0.12+: built-in plugin manager, language servers, completion, finding, the journal pages of `note` (`,j`). Ten plugins. The icons need a Nerd Font in the terminal; run `:Parsers` once for the code colors (it needs the `tree-sitter` program). | `~/.config/nvim` |
| `vim/` | The same keys for a machine that has only Vim. | `~/.vimrc` |
| `shell/aliases.sh` | Shortcuts, for bash and zsh. `dots` pulls the newest dotfiles on our-lady and juan-diego-ii. | read from the shell's rc file |
| `tmux/tmux.conf` | tmux: no mouse, long history, copy to the clipboard of the computer in front of you (OSC 52). | `~/.tmux.conf` |
| `bin/ra` | A terminal on our-lady: a new tmux session each time. `ra help`. | `~/.local/bin/ra` |
| `ssh/config.example` | The two host names everything else goes through. | copy into `~/.ssh/config` |

## A new machine

our-lady is the computer; every other machine is a window onto it and keeps no
project files of its own.

1. Install Tailscale and sign in. Install Git.
2. Make an ssh key (`ssh-keygen -t ed25519`) and add its public half to
   `~/.ssh/authorized_keys` for `ra` on our-lady.
3. Copy the two hosts from `ssh/config.example` into `~/.ssh/config` and fill in
   the addresses. Check with `ssh our-lady-away true`.
4. Clone this repository and run `./install.sh --client`. On a Mac with Homebrew it
   also installs the Fira Code font.
5. Install what the machine is for: iTerm, Neovim.
6. `ra` opens a terminal on our-lady.

A machine that only needs the editor and aliases runs `./install.sh`.

## Rules

- No secret, token, key or address is ever committed here. This repository is public.
- A machine-specific setting stays out; it goes in that machine's own files.
- Neovim's language servers start only if their programs are installed, so the same
  file works everywhere. Install the ones a machine needs with its package manager.
