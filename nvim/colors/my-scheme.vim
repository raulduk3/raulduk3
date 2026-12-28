" my-scheme: a dark grey page, soft colors. Works in Vim and Neovim.
" green: words of the language. yellow: strings. lavender: functions. blue: types and names from
" elsewhere. orange: numbers and constants. red: only what is wrong or removed. grey: comments, marks.
hi clear
if exists('syntax_on') | syntax reset | endif
let g:colors_name = 'my-scheme'
set background=dark

let s:bg = '#272727' | let s:raised = '#303030' | let s:line = '#3a3a3a' | let s:select = '#454a50'
let s:fg = '#dcdcdc' | let s:soft = '#a8a8a8' | let s:dim = '#858585'
let s:red = '#e0705f' | let s:green = '#86b87c' | let s:yellow = '#e6c56e' | let s:orange = '#dc9f6b'
let s:blue = '#7db0d5' | let s:pale = '#b6cedf' | let s:lavender = '#c3c3f5'

function! s:hi(names, fg, bg, style) abort
  for l:name in split(a:names)
    exe 'hi' l:name 'guifg=' . a:fg 'guibg=' . a:bg 'gui=' . a:style 'cterm=' . a:style
  endfor
endfunction

" the page
call s:hi('Normal', s:fg, s:bg, 'NONE')
call s:hi('NormalFloat Pmenu', s:fg, s:raised, 'NONE')
call s:hi('FloatBorder', s:dim, s:raised, 'NONE')
call s:hi('FloatTitle', s:yellow, s:raised, 'bold')
call s:hi('LineNr SignColumn FoldColumn', '#6a6a6a', 'NONE', 'NONE')
call s:hi('CursorLine CursorColumn ColorColumn', 'NONE', s:raised, 'NONE')
call s:hi('CursorLineNr', s:yellow, s:raised, 'bold')
call s:hi('Folded', s:soft, s:raised, 'NONE')
call s:hi('Visual', 'NONE', s:select, 'NONE')
call s:hi('VertSplit WinSeparator', s:line, 'NONE', 'NONE')
call s:hi('EndOfBuffer', s:bg, s:bg, 'NONE')
call s:hi('NonText Whitespace SpecialKey', '#5a5a5a', 'NONE', 'NONE')
call s:hi('Search', s:bg, s:pale, 'NONE')
call s:hi('CurSearch IncSearch', s:bg, s:yellow, 'bold')
call s:hi('MatchParen', s:yellow, s:select, 'bold')
call s:hi('PmenuSel', 'NONE', s:select, 'bold')
call s:hi('PmenuSbar', 'NONE', s:line, 'NONE')
call s:hi('PmenuThumb', 'NONE', s:dim, 'NONE')
call s:hi('StatusLine', s:soft, s:raised, 'NONE')
call s:hi('StatusLineNC', s:dim, s:raised, 'NONE')
call s:hi('TabLine TabLineFill', s:dim, s:raised, 'NONE')
call s:hi('TabLineSel', s:fg, s:bg, 'bold')
call s:hi('ErrorMsg WarningMsg Error', s:red, 'NONE', 'NONE')
call s:hi('MoreMsg Question', s:green, 'NONE', 'NONE')
call s:hi('Directory', s:blue, 'NONE', 'NONE')
call s:hi('Title', s:yellow, 'NONE', 'bold')

" code
call s:hi('Comment SpecialComment', s:dim, 'NONE', 'italic')
call s:hi('Statement Keyword Conditional Repeat Exception StorageClass', s:green, 'NONE', 'NONE')
call s:hi('String Character', s:yellow, 'NONE', 'NONE')
call s:hi('Number Float Boolean Constant', s:orange, 'NONE', 'NONE')
call s:hi('Function', s:lavender, 'NONE', 'NONE')
call s:hi('Type Structure Typedef Include PreProc Define Macro PreCondit', s:blue, 'NONE', 'NONE')
call s:hi('Identifier Label Tag', s:pale, 'NONE', 'NONE')
call s:hi('Special SpecialChar', s:orange, 'NONE', 'NONE')
call s:hi('Operator Delimiter', s:soft, 'NONE', 'NONE')
call s:hi('Todo', s:bg, s:yellow, 'bold')
call s:hi('markdownLinkText', s:blue, 'NONE', 'underline')

" changes: the line is tinted, so the code in it keeps its own colors
call s:hi('DiffAdd', 'NONE', '#2b3a2c', 'NONE')
call s:hi('DiffChange', 'NONE', '#2c353d', 'NONE')
call s:hi('DiffText', 'NONE', '#42586a', 'NONE')
call s:hi('DiffDelete', '#7a4a45', '#3a2a28', 'NONE')
call s:hi('Added GitGutterAdd', s:green, 'NONE', 'NONE')
call s:hi('Changed GitGutterChange', s:yellow, 'NONE', 'NONE')
call s:hi('Removed GitGutterDelete GitGutterChangeDelete', s:red, 'NONE', 'NONE')

" the file tree
call s:hi('NERDTreeCWD', s:dim, 'NONE', 'bold')
call s:hi('NERDTreeOpenable NERDTreeClosable NERDTreeDirSlash', s:dim, 'NONE', 'NONE')
call s:hi('NERDTreeFile NERDTreeExecFile', s:fg, 'NONE', 'NONE')
call s:hi('NERDTreeFlags', s:blue, 'NONE', 'NONE')

if !has('nvim') | finish | endif

call s:hi('DiagnosticError', s:red, 'NONE', 'NONE')
call s:hi('DiagnosticWarn', s:yellow, 'NONE', 'NONE')
call s:hi('DiagnosticInfo', s:blue, 'NONE', 'NONE')
call s:hi('DiagnosticHint', s:dim, 'NONE', 'NONE')
call s:hi('DiagnosticOk', s:green, 'NONE', 'NONE')
for s:pair in [['Error', s:red], ['Warn', s:yellow], ['Info', s:blue], ['Hint', s:dim]]
  exe 'hi DiagnosticUnderline' . s:pair[0] 'gui=undercurl guisp=' . s:pair[1]
endfor

" names that Tree-sitter and the language servers give
call s:hi('@variable @variable.parameter @lsp.type.variable', s:fg, 'NONE', 'NONE')
call s:hi('@variable.member @property @lsp.type.property', s:pale, 'NONE', 'NONE')
call s:hi('@variable.builtin @constant.builtin', s:orange, 'NONE', 'italic')
call s:hi('@module @lsp.type.namespace @constructor @type.builtin', s:blue, 'NONE', 'NONE')
call s:hi('@function.builtin', s:lavender, 'NONE', 'NONE')
call s:hi('@string.documentation', s:dim, 'NONE', 'italic')
call s:hi('@tag', s:green, 'NONE', 'NONE')
call s:hi('@tag.attribute', s:pale, 'NONE', 'NONE')
call s:hi('@markup.heading', s:yellow, 'NONE', 'bold')
call s:hi('@markup.link', s:blue, 'NONE', 'NONE')
call s:hi('@markup.raw', s:pale, 'NONE', 'NONE')

" the status line, and the search window
call s:hi('StatusBranch', s:green, s:raised, 'bold')
call s:hi('StatusFile', s:fg, s:raised, 'NONE')
call s:hi('StatusError', s:red, s:raised, 'NONE')
call s:hi('StatusWarn', s:yellow, s:raised, 'NONE')
call s:hi('SnacksPickerDir', s:dim, 'NONE', 'NONE')
call s:hi('SnacksPickerMatch', s:yellow, 'NONE', 'bold')
call s:hi('SnacksPickerSearch', s:yellow, s:select, 'bold')
