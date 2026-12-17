#!/bin/sh
# install.sh [--client]
# Links this repository's configuration into the home folder. Safe to run again.
# Anything already in the way is kept beside it as NAME.bak-DATE.
#   ./install.sh            editor and shell: Neovim, Vim, tmux, the shared aliases, agy
#   ./install.sh --client   also what a window onto our-lady needs: ra, Zed, the Fira Code font
set -eu
here=$(cd "$(dirname "$0")" && pwd)
stamp=$(date +%Y%m%d)
client=no; [ "${1:-}" = --client ] && client=yes

link() {
  src=$1 dst=$2
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then return 0; fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mv "$dst" "$dst.bak-$stamp"; echo "kept the old $dst as $dst.bak-$stamp"
  fi
  ln -s "$src" "$dst"; echo "linked $dst"
}

link "$here/nvim" "$HOME/.config/nvim"
link "$here/vim/vimrc" "$HOME/.vimrc"
link "$here/nvim/colors" "$HOME/.vim/colors"
link "$here/tmux/tmux.conf" "$HOME/.tmux.conf"
# The Antigravity CLI installs itself in ~/.gemini/bin; put it on PATH where it is installed.
[ ! -x "$HOME/.gemini/bin/agy" ] || link "$HOME/.gemini/bin/agy" "$HOME/.local/bin/agy"

line=". \"$here/shell/aliases.sh\""
case ${SHELL:-} in */bash) rc=$HOME/.bashrc;; *) rc=$HOME/.zshrc;; esac
touch "$rc"
grep -qF "$line" "$rc" || { printf '\n# Shared shortcuts (%s).\n%s\n' "$here" "$line" >> "$rc"; echo "added the aliases to $rc"; }

if [ $client = yes ]; then
  link "$here/bin/ra" "$HOME/.local/bin/ra"
  link "$here/zed/settings.json" "$HOME/.config/zed/settings.json"
  link "$here/zed/keymap.json" "$HOME/.config/zed/keymap.json"
  link "$here/zed/themes/ra.json" "$HOME/.config/zed/themes/ra.json"
  cli=/Applications/Zed.app/Contents/MacOS/cli
  [ ! -x "$cli" ] || link "$cli" "$HOME/.local/bin/zed"
  grep -qs '^Host our-lady-away' "$HOME/.ssh/config" ||
    echo "to do: add the two hosts from $here/ssh/config.example to ~/.ssh/config"
  # Fira Code: the font of Zed and the terminal, with ligatures.
  if command -v brew >/dev/null 2>&1 && [ "$(uname)" = Darwin ]; then
    brew list --cask font-fira-code >/dev/null 2>&1 ||
      brew install --cask font-fira-code ||
      echo "to do: install the Fira Code font (brew install --cask font-fira-code)"
  elif ! fc-list 2>/dev/null | grep -q 'Fira Code'; then
    echo "to do: install the Fira Code font"
  fi
fi

case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) echo "to do: put ~/.local/bin on PATH";; esac
missing=
for tool in git nvim rg tmux; do command -v $tool >/dev/null 2>&1 || missing="$missing $tool"; done
[ -z "$missing" ] || echo "not installed here:$missing"
echo done
