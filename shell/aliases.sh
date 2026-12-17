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
if [ "$(uname)" = Linux ]; then alias ls="ls --color=auto"; alias grep="grep --color=auto"; fi

# A machine that is a window onto our-lady has `ra` (bin/ra; `ra help`).
if command -v ra >/dev/null 2>&1; then
  alias ral='ra ls'
  rai() { ssh -t our-lady-away ai "$@"; }   # the ai menu; rai NAME goes to that project
  alias morty='ra run agent morty'   # talk to an agent in its own session
  alias neo='ra run agent neo'
  # rz dev/our-lady: open a folder of our-lady's home in Zed, working there over ssh
  rz() { zed "ssh://our-lady-away/home/ra/${1:-dev}"; }
fi
