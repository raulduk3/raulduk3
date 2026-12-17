-- One file, the same on every machine. Neovim 0.12 or newer.
-- Everything that can be built in is: the plugin manager, language servers,
-- completion, file finding and search. No AI inside it: agents work in their own
-- copies, and this is where their work is read and taken, a hunk at a time.
vim.g.mapleader = '\\'
local o, map = vim.opt, vim.keymap.set
local au = vim.api.nvim_create_autocmd

-- look
o.termguicolors = true
o.number = true
o.cursorline = true
o.laststatus = 0
o.signcolumn = 'yes'
o.scrolloff = 999            -- cursor stays in the middle of the page
o.splitright = true; o.splitbelow = true
o.winborder = 'rounded'
pcall(vim.cmd.colorscheme, 'my-scheme')
au('TermOpen', { command = 'setlocal nonumber' })
au('TextYankPost', { callback = function() vim.hl.on_yank({ timeout = 150 }) end })

-- editing
o.autoindent = true; o.expandtab = false; o.tabstop = 4; o.shiftwidth = 4
o.updatetime = 300
o.backup = false; o.writebackup = false
o.undofile = true            -- undo survives closing the file
o.ignorecase = true; o.smartcase = true
o.inccommand = 'split'       -- see a :s before it happens
vim.filetype.add({ extension = { tera = 'html' } })

-- clipboard. Over ssh a yank goes to the clipboard of the computer in front of you
-- (OSC 52); a paste comes from the terminal, which is faster and never hangs.
o.clipboard = 'unnamedplus'
if vim.env.SSH_TTY then
  local osc = require('vim.ui.clipboard.osc52')
  local last = function() return { vim.fn.split(vim.fn.getreg('"'), '\n'), vim.fn.getregtype('"') } end
  vim.g.clipboard = { name = 'osc52 (copy only)',
    copy = { ['+'] = osc.copy('+'), ['*'] = osc.copy('*') }, paste = { ['+'] = last, ['*'] = last } }
end

-- finding, with what is already there: git or ripgrep lists the files, :find
-- matches them loosely, :grep searches them and fills the quickfix list.
local has_rg = vim.fn.executable('rg') == 1
function _G.FindFiles(arg)
  local files = vim.fn.systemlist('git ls-files --cached --others --exclude-standard 2>/dev/null')
  if vim.v.shell_error ~= 0 or #files == 0 then
    files = has_rg and vim.fn.systemlist('rg --files --hidden -g "!.git"') or vim.fn.glob('**/*', false, true)
  end
  return arg == '' and files or vim.fn.matchfuzzy(files, arg)
end
o.findfunc = 'v:lua.FindFiles'
o.wildmode = { 'longest:full', 'full' }; o.wildoptions = { 'pum', 'fuzzy' }
if has_rg then o.grepprg = 'rg --vimgrep --smart-case --hidden -g "!.git"'; o.grepformat = '%f:%l:%c:%m' end
map('n', ',p', ':find ')
map('n', ',/', ':silent grep!  | copen<S-Left><S-Left><Left>')
map('n', ']q', '<Cmd>cnext<CR>'); map('n', '[q', '<Cmd>cprev<CR>')

-- plugins: six, fetched by Neovim's own manager, which asks before it downloads.
-- NVIM_NOPLUG=1 starts without them.
if not vim.env.NVIM_NOPLUG then
  local gh = function(x) return 'https://github.com/' .. x end
  vim.pack.add({
    gh('nvim-tree/nvim-tree.lua'),      -- the file tree, on the right
    gh('junegunn/goyo.vim'),            -- writing
    gh('junegunn/limelight.vim'),
    gh('lewis6991/gitsigns.nvim'),      -- changes in the margin; keep or refuse one hunk
    gh('sindrets/diffview.nvim'),       -- a whole branch's diff, file by file
    gh('Asheq/close-buffers.vim'),
  })
end
local has = function(name) local ok, m = pcall(require, name); return ok and m or nil end

local tree = has('nvim-tree')
if tree then
  vim.g.loaded_netrw = 1; vim.g.loaded_netrwPlugin = 1
  tree.setup({ view = { side = 'right', width = 32 }, filters = { dotfiles = false, git_ignored = false },
               renderer = { icons = { show = { file = false, folder = false, folder_arrow = true, git = false } } } })
  local api = require('nvim-tree.api')
  au('VimEnter', { callback = function() api.tree.toggle({ focus = false }) end })
  au('BufEnter', { nested = true, callback = function()   -- the tree alone is not a reason to stay open
    if #vim.api.nvim_list_wins() == 1 and vim.bo.filetype == 'NvimTree' then vim.cmd('quit') end end })
  map('n', ',d', api.tree.toggle)
  map('n', '<C-n>', api.tree.focus)
end

-- writing: Goyo with Limelight, the tree out of the way, tmux pane zoomed
vim.g.goyo_width = 85
vim.g.limelight_conceal_ctermfg = 240
vim.g.limelight_conceal_guifg = '#777777'
vim.g.limelight_bop = '^.*$'
vim.g.limelight_paragraph_span = 1
local function tmux(cmd) if vim.env.TMUX then vim.fn.system('tmux ' .. cmd) end end
au('User', { pattern = 'GoyoEnter', nested = true, callback = function()
  if tree then require('nvim-tree.api').tree.close() end
  tmux('set status off'); tmux("list-panes -F '#F' | grep -q Z || tmux resize-pane -Z")
  o.showmode = false; o.showcmd = false; vim.cmd('Limelight') end })
au('User', { pattern = 'GoyoLeave', nested = true, callback = function()
  tmux('set status on'); tmux("list-panes -F '#F' | grep -q Z && tmux resize-pane -Z")
  o.showmode = true; o.showcmd = true; vim.cmd('Limelight!') end })

-- language servers, built in. Each starts only if its program is installed, so the
-- same file works on a machine that has two of them and on one that has ten.
local servers = {
  pyright  = { cmd = { 'pyright-langserver', '--stdio' }, filetypes = { 'python' },
               root_markers = { 'pyproject.toml', 'setup.py', 'requirements.txt', '.git' },
               settings = { python = { analysis = { autoSearchPaths = true, useLibraryCodeForTypes = true } } } },
  ruff     = { cmd = { 'ruff', 'server' }, filetypes = { 'python' }, root_markers = { 'pyproject.toml', 'ruff.toml', '.git' } },
  ts       = { cmd = { 'typescript-language-server', '--stdio' },
               filetypes = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' },
               root_markers = { 'tsconfig.json', 'package.json', '.git' } },
  eslint   = { cmd = { 'vscode-eslint-language-server', '--stdio' },
               filetypes = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' },
               root_markers = { 'eslint.config.mjs', 'eslint.config.js', 'eslint.config.ts', '.eslintrc.json' },
               settings = { validate = 'on', run = 'onType', workingDirectory = { mode = 'auto' },
                            experimental = { useFlatConfig = true }, nodePath = '', rulesCustomizations = {},
                            problems = {}, codeAction = { disableRuleComment = { enable = true }, showDocumentation = { enable = true } } } },
  tailwind = { cmd = { 'tailwindcss-language-server', '--stdio' },
               filetypes = { 'html', 'css', 'javascriptreact', 'typescriptreact' },
               root_markers = { 'tailwind.config.js', 'tailwind.config.ts', 'postcss.config.mjs' } },
  json     = { cmd = { 'vscode-json-language-server', '--stdio' }, filetypes = { 'json', 'jsonc' }, root_markers = { '.git' } },
  clangd   = { cmd = { 'clangd' }, filetypes = { 'c', 'cpp', 'objc', 'objcpp' },
               root_markers = { 'compile_commands.json', 'compile_flags.txt', '.clangd', '.git' } },
  bash     = { cmd = { 'bash-language-server', 'start' }, filetypes = { 'sh', 'bash' }, root_markers = { '.git' } },
  lua      = { cmd = { 'lua-language-server' }, filetypes = { 'lua' }, root_markers = { '.luarc.json', '.git' },
               settings = { Lua = { runtime = { version = 'LuaJIT' }, diagnostics = { globals = { 'vim' } },
                                    workspace = { library = { vim.env.VIMRUNTIME }, checkThirdParty = false } } } },
  rust     = { cmd = { 'rust-analyzer' }, filetypes = { 'rust' }, root_markers = { 'Cargo.toml', '.git' } },
  texlab   = { cmd = { 'texlab' }, filetypes = { 'tex', 'plaintex', 'bib' }, root_markers = { '.latexmkrc', '.git' } },
}
for name, cfg in pairs(servers) do
  if vim.fn.executable(cfg.cmd[1]) == 1 then vim.lsp.config(name, cfg); vim.lsp.enable(name) end
end
-- Built-in keys once a server is attached: K hover, grn rename, gra action,
-- grr references, gri implementation, gO symbols, [d and ]d diagnostics.
o.completeopt = { 'menuone', 'noselect', 'popup', 'fuzzy' }
au('LspAttach', { callback = function(ev)
  local client = vim.lsp.get_client_by_id(ev.data.client_id)
  if client and client:supports_method('textDocument/completion') then
    vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
  end
  map('n', 'gd', vim.lsp.buf.definition, { buffer = ev.buf })
end })
vim.diagnostic.config({ virtual_text = true, severity_sort = true, virtual_lines = false })
map('n', ',e', function()   -- the whole message for this line, under it
  vim.diagnostic.config({ virtual_lines = not vim.diagnostic.config().virtual_lines and { current_line = true } or false })
end)
map('n', ',i', function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled()) end)
vim.api.nvim_create_user_command('Format', function() vim.lsp.buf.format({ async = true }) end, {})
map('n', ',f', '<Cmd>Format<CR>')
local pum = function() return vim.fn.pumvisible() == 1 end
map('i', '<Tab>', function() return pum() and '<C-n>' or '<Tab>' end, { expr = true })
map('i', '<S-Tab>', function() return pum() and '<C-p>' or '<C-h>' end, { expr = true })
map('i', '<CR>', function() return pum() and '<C-y>' or '<CR>' end, { expr = true })
map('i', '<C-Space>', '<C-x><C-o>')

-- reading an agent's work. :Review opens every change on this branch against where
-- it started, and the margin shows the same changes, so one hunk can be looked at
-- (,hp) or refused (,hr) before the work merges. With no argument the base is the
-- goal a task belongs to, or the goal's own base, or develop, or main.
local function review_base()
  local top = vim.fn.systemlist('git rev-parse --show-toplevel')[1]
  if vim.v.shell_error ~= 0 then return nil end
  if vim.fn.filereadable(top .. '/TASK') == 1 then          -- a task copy: against its goal
    return vim.fn.systemlist("git for-each-ref --format='%(refname:short)' refs/heads/goal")[1]
  end
  for _, line in ipairs(vim.fn.filereadable(top .. '/.tasks/goal') == 1 and vim.fn.readfile(top .. '/.tasks/goal') or {}) do
    local base = line:match('^base=(.+)'); if base then return base end   -- a goal: against its base
  end
  for _, branch in ipairs({ 'develop', 'main', 'master' }) do
    vim.fn.system({ 'git', 'rev-parse', '--verify', '--quiet', branch })
    if vim.v.shell_error == 0 then return branch end
  end
end
vim.api.nvim_create_user_command('Review', function(a)
  local base = a.args ~= '' and a.args or review_base()
  if not base then return vim.notify('Review: give a branch, as in :Review main', vim.log.levels.WARN) end
  local signs = has('gitsigns'); if signs then signs.change_base(base, true) end
  vim.cmd('DiffviewOpen ' .. base .. '...HEAD')
end, { nargs = '?' })
local signs = has('gitsigns')
if signs then
  signs.setup()
  map('n', ']h', function() signs.nav_hunk('next') end)
  map('n', '[h', function() signs.nav_hunk('prev') end)
  map('n', ',hp', signs.preview_hunk)
  map('n', ',hr', signs.reset_hunk)        -- refuse this hunk
  map('n', ',hs', signs.stage_hunk)
  map('n', ',hb', function() signs.blame_line({ full = true }) end)
end
map('n', ',r', '<Cmd>Review<CR>')
map('n', ',R', '<Cmd>DiffviewClose<CR>')

-- the owner's keys, as they were
map('n', '<A-j>', '<Cmd>m .+1<CR>=='); map('n', '<A-k>', '<Cmd>m .-2<CR>==')
map('v', '<A-j>', ":m '>+1<CR>gv=gv"); map('v', '<A-k>', ":m '<-2<CR>gv=gv")
map('t', '<Esc>', '<C-\\><C-n>')
map('n', ',m', '<Cmd>tabn<CR>'); map('n', ',n', '<Cmd>tabp<CR>')
map('n', ',.', '<Cmd>bn<CR>');   map('n', ',,', '<Cmd>bp<CR>')
map('n', ',q', '<Cmd>qa!<CR>')
map('n', ',g', '<Cmd>Goyo<CR>')
