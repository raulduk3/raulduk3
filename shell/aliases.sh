# Shortcuts, the same on every machine. Works in bash and zsh. install.sh adds the
# one line to the shell's rc file that reads this.
alias c="clear; clear"
alias p3="python3"
alias g="git"
alias gs="git status"
alias ga="git add"
alias gc="git add -A; git commit -a -m"
alias gr="git rebase"
alias gcl="git clone"
alias gb="git branch"
alias gbd="git branch -d"
alias gco="git checkout"
alias gp="git push"
alias gl="git log"
alias glgg="git log --graph --oneline --all --decorate --color"
if command -v nvim >/dev/null 2>&1; then alias v="nvim"; alias vim="nvim"; fi

# Scripts of this repository, from the place where it is checked out.
ra_dots=${BASH_SOURCE[0]:-$0}; ra_dots=$(cd "$(dirname "$ra_dots")/.." && pwd)
alias pf="$ra_dots/print-files.sh"
alias ur="$ra_dots/update-resume.sh"
unset ra_dots
# The journal: commit and push it (on the machine that has ~/journal).
if [ -d "$HOME/journal" ]; then
  alias uj='cd ~/journal && git add -A && git commit -m "vault update $(date +%Y-%m-%d)" && git push origin main'
fi
# dots: bring the newest dotfiles from GitHub to our-lady and juan-diego-ii. Run it on either.
# It looks at both copies first and changes neither if one has work that is not committed
# and pushed. It never commits or pushes. `dots HOST` uses HOST as the second machine.
dots() {
  local other step
  if [ -n "${1:-}" ]; then other=$1
  elif [ "$(uname -n)" = our-lady ]; then other=juan-diego-ii
  else other=our-lady-away; fi
  # The copy in use is the one that ~/.config/nvim links to.
  step='d=$(readlink "$HOME/.config/nvim") && cd "${d%/nvim}" || { echo "no dotfiles link here"; exit 1; }
    [ "$(git branch --show-current)" = main ] || { echo "$(uname -n): not on main"; exit 1; }
    git fetch -q origin main || exit 1'
  local check=$step'
    [ -z "$(git status --porcelain)" ] || { echo "$(uname -n): changes that are not committed"; git status -s; exit 1; }
    [ -z "$(git log --oneline origin/main..main)" ] || { echo "$(uname -n): commits that are not pushed"; exit 1; }'
  local pull=$step'
    git merge -q --ff-only origin/main && echo "$(uname -n): $(git log -1 --format="%h %s")"'
  sh -c "$check" && ssh -o ConnectTimeout=10 "$other" "$check" ||
    { echo "dots: stopped, nothing changed"; return 1; }
  sh -c "$pull" && ssh -o ConnectTimeout=10 "$other" "$pull"
}

if [ "$(uname)" = Linux ]; then alias ls="ls --color=auto"; alias grep="grep --color=auto"; fi

# A machine that is a window onto our-lady has `ra` (bin/ra; `ra help`).
if command -v ra >/dev/null 2>&1; then
  alias ral='ra ls'
  rai() { ssh -t our-lady-away ai "$@"; }   # the ai menu; rai NAME goes to that project
  alias morty='ra run agent morty'   # talk to an agent in its own session
  alias neo='ra run agent neo'
fi
