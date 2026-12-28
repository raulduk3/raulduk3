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
o.laststatus = 3             -- one status line for the whole screen; its text is below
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
  local files = vim.fn.systemlist('git ls-files --cached --others --exclude-standard :/ 2>/dev/null')
  if vim.v.shell_error ~= 0 or #files == 0 then
    files = has_rg and vim.fn.systemlist('rg --files --hidden -g "!.git"') or vim.fn.glob('**/*', false, true)
  end
  return arg == '' and files or vim.fn.matchfuzzy(files, arg)
end
o.findfunc = 'v:lua.FindFiles'
o.wildmode = { 'longest:full', 'full' }; o.wildoptions = { 'pum', 'fuzzy' }
if has_rg then o.grepprg = 'rg --vimgrep --smart-case --hidden -g "!.git"'; o.grepformat = '%f:%l:%c:%m' end
map('n', ',p', ':find ')
map('n', ',/', function()          -- type the words; the path after them is the top of the repository
  local up = vim.fn.systemlist('git rev-parse --show-cdup 2>/dev/null')[1] or ''
  local tail = ' ' .. up .. ' | copen'
  return ':silent grep! ' .. tail .. ('<Left>'):rep(#tail)
end, { expr = true })
map('n', ']q', '<Cmd>cnext<CR>'); map('n', '[q', '<Cmd>cprev<CR>')

-- plugins: ten, fetched by Neovim's own manager, which asks before it downloads.
-- NVIM_NOPLUG=1 starts without them.
if not vim.env.NVIM_NOPLUG then
  local gh = function(x) return 'https://github.com/' .. x end
  vim.pack.add({
    gh('preservim/nerdtree'),           -- the file tree, on the left
    gh('junegunn/goyo.vim'),            -- writing
    gh('junegunn/limelight.vim'),
    gh('lewis6991/gitsigns.nvim'),      -- changes in the margin; keep or refuse one hunk
    gh('sindrets/diffview.nvim'),       -- a whole branch's diff, file by file
    gh('Asheq/close-buffers.vim'),
    gh('nvim-treesitter/nvim-treesitter'), -- code colored by its structure
    gh('folke/snacks.nvim'),            -- only its search window, for ,p and ,/
    gh('nvim-tree/nvim-web-devicons'),  -- file icons: the terminal needs a Nerd Font
    gh('ryanoasis/vim-devicons'),       -- the same, in NERDTree
  })
end
local has = function(name) local ok, m = pcall(require, name); return ok and m or nil end

-- NERDTree, on the left. It opens with Neovim and leaves the cursor in the file.
vim.g.NERDTreeWinPos = 'left'
vim.g.NERDTreeMinimalUI = 1
vim.g.NERDTreeAutoDeleteBuffer = 1
vim.g.NERDTreeStatusline = -1           -- the one status line is enough
vim.g.WebDevIconsUnicodeDecorateFolderNodes = 1
vim.g.DevIconsEnableFoldersOpenClose = 1
vim.g.NERDTreeDirArrowExpandable = vim.fn.nr2char(0xeab6)   -- chevrons of the Nerd Font
vim.g.NERDTreeDirArrowCollapsible = vim.fn.nr2char(0xeab4)
au('FileType', { pattern = 'nerdtree', callback = function(ev)   -- no * after each executable file
  vim.schedule(function() if vim.api.nvim_buf_is_valid(ev.buf) then vim.api.nvim_buf_call(ev.buf, function()
    vim.cmd([[silent! syntax match NERDTreeExecMark /\*$/ conceal containedin=ALL]]) end) end end) end })
local function close_tree() if vim.fn.exists(':NERDTreeClose') == 2 then vim.cmd('NERDTreeClose') end end
-- Newest at the top. NERDTree sorts folders only by name, so this gives it the time of each entry instead.
au('SourcePost', { pattern = '*/NERD_tree.vim', callback = function() vim.cmd([[
  function! g:NERDTreePath.getSortKey() dict
    return [-getftime(self.str()), self.getLastPathComponent(0)]
  endfunction]]) end })
au('VimEnter', { nested = true, callback = function()   -- not over a journal page or a folder
  if vim.fn.exists(':NERDTree') == 2 and vim.fn.exists('b:NERDTree') == 0 and not vim.api.nvim_buf_get_name(0):find('/journal/', 1, true) then
    vim.cmd('NERDTree | wincmd p') end end })
vim.cmd([[autocmd BufEnter * nested if tabpagenr('$') == 1 && winnr('$') == 1 && exists('b:NERDTree') && b:NERDTree.isTabTree() | quit | endif]])
map('n', ',d', '<Cmd>NERDTreeToggle<CR>')
map('n', '<C-n>', '<Cmd>silent! NERDTreeMirror<CR><Cmd>NERDTreeFocus<CR>')

-- the working folder follows the file; ,p and ,/ still look through the whole repository
au('BufEnter', { callback = function() if vim.bo.buftype == '' then vim.cmd('silent! lcd %:p:h') end end })

-- the search window, with a preview. Without the plugin, ,p and ,/ stay as they are above.
local snacks = has('snacks')
if snacks then
  snacks.setup({ picker = { enabled = true, ui_select = false } })
  local function top() return vim.fs.root(0, '.git') or vim.fn.getcwd() end
  map('n', ',p', function() snacks.picker.files({ cwd = top(), hidden = true }) end)
  map('n', ',/', function() snacks.picker.grep({ cwd = top(), hidden = true }) end)
end

-- Tree-sitter: a language is colored by its structure when its parser is installed; without one
-- the older coloring stays. :Parsers builds them, once on each machine. It needs tree-sitter and cc.
vim.api.nvim_create_user_command('Parsers', function()
  -- A Mac can hold an SDK that is newer than its linker; this one always matches the installed tools.
  local sdk = '/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk'
  if not vim.env.SDKROOT and vim.uv.fs_stat(sdk) then vim.env.SDKROOT = sdk end
  require('nvim-treesitter').install({ 'python', 'javascript', 'typescript', 'tsx', 'rust', 'bash', 'json',
    'html', 'css', 'toml', 'yaml', 'cpp', 'diff', 'dockerfile' }):wait(300000)
end, {})
au('PackChanged', { callback = function(ev)   -- new plugin version: its parsers must match
  if ev.data.spec.name == 'nvim-treesitter' and ev.data.kind == 'update' then vim.schedule(function() vim.cmd('TSUpdate') end) end end })
au('FileType', { callback = function(ev) pcall(vim.treesitter.start, ev.buf) end })

-- the status line: branch, file, problems; then file type and place
function _G.StatusLine()
  local buf = vim.api.nvim_win_get_buf(vim.g.statusline_winid or 0)
  local ft, out = vim.bo[buf].filetype, {}
  local branch = vim.b[buf].gitsigns_head
  if branch and branch ~= '' then out[#out + 1] = '%#StatusBranch# ' .. branch:gsub('%%', '%%%%') end
  out[#out + 1] = '%#StatusFile#' .. (ft == 'nerdtree' and 'files' or '%t%( %m%r%)')
  for _, p in ipairs({ { 'ERROR', 'StatusError', '●' }, { 'WARN', 'StatusWarn', '▲' } }) do
    local n = #vim.diagnostic.get(buf, { severity = vim.diagnostic.severity[p[1]] })
    if n > 0 then out[#out + 1] = ('%%#%s#%s %d'):format(p[2], p[3], n) end
  end
  return ' ' .. table.concat(out, '   ') .. '%#StatusLine#%=' .. ft .. '   %l:%c   %P '
end
o.statusline = '%!v:lua.StatusLine()'

-- writing: Goyo with Limelight, the tree out of the way, tmux pane zoomed
vim.g.goyo_width = 85
vim.g.limelight_conceal_ctermfg = 240
vim.g.limelight_conceal_guifg = '#777777'
vim.g.limelight_bop = '^.*$'
vim.g.limelight_paragraph_span = 1
local function tmux(cmd) if vim.env.TMUX then vim.fn.system('tmux ' .. cmd) end end
au('User', { pattern = 'GoyoEnter', nested = true, callback = function()
  close_tree()
  tmux('set status off'); tmux("list-panes -F '#F' | grep -q Z || tmux resize-pane -Z")
  o.showmode = false; o.showcmd = false; vim.cmd('Limelight') end })
au('User', { pattern = 'GoyoLeave', nested = true, callback = function()
  tmux('set status on'); tmux("list-panes -F '#F' | grep -q Z && tmux resize-pane -Z")
  o.showmode = true; o.showcmd = true; vim.cmd('Limelight!') end })

-- the journal: ~/journal/log/YYYY/MM/DD.txt, the files `note` opens. A page opens ready to write
-- (Goyo, no tree, wrapped, spelled) and saves itself once written in. ,j today; [d and ]d the page
-- before and after; ,t a new line stamped with the time. A new day starts with the last page's "# Tomorrow".
local J = (vim.env.OL_JOURNAL or (vim.env.HOME .. '/journal')) .. '/log/'
local function page(t) return J .. os.date('%Y/%m/%d', t) .. '.txt' end
local function title(t)
  local d = tonumber(os.date('%d', t))
  local th = (d % 100 >= 11 and d % 100 <= 13) and 'th' or ({ 'st', 'nd', 'rd' })[d % 10] or 'th'
  return os.date('%B ', t) .. d .. th .. os.date(' %Y', t)
end
local function last_tomorrow(before)   -- the "# Tomorrow" lines of the latest page before this one
  local pages = vim.fn.sort(vim.fn.glob(J .. '*/*/*.txt', false, true))
  for i = #pages, 1, -1 do
    if pages[i] < before then
      local out, on = {}, false
      for _, l in ipairs(vim.fn.readfile(pages[i])) do
        if l:match('^# ') then on = (l == '# Tomorrow') elseif on and l ~= '' then out[#out + 1] = l end
      end
      return out
    end
  end
  return {}
end
local function fill(ev)                -- a new page: title, last page's "# Tomorrow", Notes
  local y, m, d = ev.file:match('/log/(%d+)/(%d+)/(%d+)%.txt$'); if not y then return end
  local t = os.time({ year = y, month = m, day = d, hour = 12 })
  local lines = { '---', 'title: ' .. title(t), '---', '' }
  local planned = last_tomorrow(ev.file)
  if #planned > 0 then vim.list_extend(lines, { '# Today' }); vim.list_extend(lines, planned); lines[#lines + 1] = '' end
  vim.list_extend(lines, { '# Notes', '', '' })
  vim.api.nvim_buf_set_lines(ev.buf, 0, -1, false, lines)
  vim.bo[ev.buf].modified = false       -- an untouched page is not a page written
  vim.schedule(function() vim.cmd('normal! G') end)
end
vim.api.nvim_create_autocmd('BufNewFile', { pattern = J .. '*', callback = fill })   -- `note` and ,j alike
-- a new topic note starts with the one block that every note has; the title comes from the file name
au('BufNewFile', { pattern = { vim.env.HOME .. '/journal/notes/*.txt', vim.env.HOME .. '/journal/people/*.txt', vim.env.HOME .. '/library/*.txt' },
  callback = function(ev)
    local name = vim.fn.fnamemodify(ev.file, ':t:r'):gsub('-', ' '):gsub('^%l', string.upper)
    vim.api.nvim_buf_set_lines(ev.buf, 0, -1, false, { '---', 'title: ' .. name, 'created: ' .. os.date('%Y-%m-%d'), 'tags: #', '---', '', '' })
    vim.bo[ev.buf].modified = false
    vim.schedule(function() vim.cmd('normal! G') end)
  end })
local function open_page(t)
  local f = page(t)
  vim.fn.mkdir(vim.fn.fnamemodify(f, ':h'), 'p')
  vim.cmd.edit(vim.fn.fnameescape(f))
end
local function step(dir)               -- the next page that exists; past the last one, today
  local pages, here = vim.fn.sort(vim.fn.glob(J .. '*/*/*.txt', false, true)), vim.api.nvim_buf_get_name(0)
  for i = dir > 0 and 1 or #pages, dir > 0 and #pages or 1, dir do
    if (dir > 0 and pages[i] > here) or (dir < 0 and pages[i] < here) then return vim.cmd.edit(vim.fn.fnameescape(pages[i])) end
  end
  if dir > 0 and here ~= page(os.time()) then open_page(os.time()) end
end
map('n', ',j', function() open_page(os.time()) end)
vim.api.nvim_create_autocmd('BufEnter', { pattern = J .. '*', callback = function(ev)
  local b = { buffer = ev.buf }
  vim.bo[ev.buf].filetype = 'markdown'
  vim.opt_local.wrap = true; vim.opt_local.linebreak = true; vim.opt_local.spell = true
  vim.opt_local.number = false; vim.opt_local.signcolumn = 'no'; vim.opt_local.conceallevel = 2
  map('n', '[d', function() step(-1) end, b)
  map('n', ']d', function() step(1) end, b)
  map('n', ',t', function() vim.cmd('normal! G'); vim.fn.append('$', os.date('%H:%M ')); vim.cmd('normal! G'); vim.cmd('startinsert!') end, b)
  close_tree()
  vim.schedule(function() if vim.fn.exists(':Goyo') == 2 and vim.fn.exists('#goyo') == 0 then vim.cmd('Goyo') end end)
end })
vim.api.nvim_create_autocmd({ 'InsertLeave', 'TextChanged', 'FocusLost', 'BufLeave' }, { pattern = J .. '*',
  callback = function(ev) if vim.bo[ev.buf].modified then vim.api.nvim_buf_call(ev.buf, function() vim.cmd('silent! write') end) end end })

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
local diffview = has('diffview')
if diffview then
  diffview.setup({ signs = { fold_closed = vim.fn.nr2char(0xeab6), fold_open = vim.fn.nr2char(0xeab4), done = '✓' }, use_icons = has('nvim-web-devicons') ~= nil })
end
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
