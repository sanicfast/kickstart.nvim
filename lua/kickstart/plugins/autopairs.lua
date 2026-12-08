-- autopairs
-- https://github.com/windwp/nvim-autopairs

vim.pack.add { 'https://github.com/windwp/nvim-autopairs' }
require('nvim-autopairs').setup {}

-- Fix: autopairs' default CR expansion for pairs is
--   <c-g>u<CR><CMD>normal! ====<CR><up><end><CR>
-- The final <CR> creates the middle line and asks indentexpr for its indent.
-- nvim-treesitter's go indent query returns 0 for an empty line inside a
-- block (gofmt-consistent: gofmt keeps such lines truly empty), so the middle
-- line was born unindented with the cursor at col 0 — and `==` can't fix it
-- because it consults the same indentexpr. Verified: :echo getline('.') empty
-- after the expansion, == no-op, zr/zR irrelevant, nothing edits the buffer on
-- Esc (full autocmd audit).
--
-- Replacement for `{`: build the expansion explicitly, indentexpr-free.
-- From `{|}` (insert), with N = leading-indent width of the `{` line:
--   <Esc>l  cursor onto '}'    x  delete it          -> "PRE{"
--   a<CR>   open a new line (autoindent junk...)
--   <C-o>d$ clear the junk deterministically
--   (N+1) literal tabs          middle line, cursor at its end
--   <CR><C-o>d$ + (N) tabs + '}' closing line
--   <Esc>kA back to the middle line, insert mode, after the tabs
-- One Enter, VSCode-style. The middle line carries trailing tabs during
-- editing (cursor correctly placed); gofmt-on-save strips them afterwards,
-- which is exactly the canonical Go form. <C-g>u keeps it one undo group.
-- Note: goftplugin forces tabs for .go, so counting indent chars = tab count.
do
  local ap = require('nvim-autopairs')
  for _, rule in ipairs(ap.config.rules) do
    if rule.start_pair == '{' and rule.end_pair == '}' then
      rule:replace_map_cr(function(opts)
        local indent = opts.line:match('^[\t ]*') or ''
        local inner = string.rep('\t', #indent + 1)
        local outer = string.rep('\t', #indent)
        return '<C-g>u<Esc>lxa<CR><C-o>d$' .. inner
          .. '<CR><C-o>d$' .. outer .. '}<Esc>kA'
      end)
    end
  end
  ap.force_attach()
end
