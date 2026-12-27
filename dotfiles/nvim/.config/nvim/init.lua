-- Neovim 0.13+. Plugins: :packupdate reviews updates, :packdel NAME removes one.
vim.g.mapleader = " "

-- nvim-tree replaces netrw; set before anything loads it.
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

---------------------------------------------------------------- Options
local o = vim.opt
o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
o.scrolloff = 8
o.wrap = false
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.ignorecase = true
o.smartcase = true
o.inccommand = "split"
o.splitright = true
o.splitbelow = true
o.undofile = true
o.confirm = true
o.clipboard = "unnamedplus"
o.winborder = "rounded"
o.autocomplete = true
o.complete = ".,w,b" -- from open files; language servers take over below
o.completeopt = "menuone,noselect,popup"
o.list = true
o.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- Keep the terminal's own background.
vim.api.nvim_create_autocmd("ColorScheme", {
  callback = function()
    for _, name in ipairs({ "Normal", "NormalNC", "SignColumn" }) do
      vim.api.nvim_set_hl(0, name, { bg = "NONE", ctermbg = "NONE", update = true })
    end
  end,
})
vim.cmd.colorscheme("catppuccin")
vim.diagnostic.config({ virtual_text = true })

---------------------------------------------------------------- Plugins
local gh = function(repo)
  return { src = "https://github.com/" .. repo, version = vim.version.range("*") }
end
-- Parsers must match the plugin, so rebuild them whenever it updates.
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(event)
    if event.data.spec.name == "nvim-treesitter" and event.data.kind == "update" then
      vim.schedule(function() vim.cmd("TSUpdate") end)
    end
  end,
})
vim.pack.add({
  gh("nvim-tree/nvim-tree.lua"),
  -- File icons; needs a Nerd Font (steps/45-look.sh). Its tags are old, so follow master.
  { src = "https://github.com/nvim-tree/nvim-web-devicons", version = "master" },
  gh("nvim-lua/plenary.nvim"),
  gh("nvim-telescope/telescope.nvim"),
  gh("neovim/nvim-lspconfig"),
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
}, { confirm = false })

require("nvim-tree").setup({
  on_attach = function(buf)
    local api = require("nvim-tree.api")
    api.config.mappings.default_on_attach(buf)
    vim.keymap.del("n", "<C-k>", { buffer = buf }) -- keep Ctrl+hjkl for windows
    local function tree(key, action, desc)
      vim.keymap.set("n", key, action, { buffer = buf, nowait = true, desc = desc })
    end
    tree("l", api.node.open.edit, "Open")
    tree("h", api.node.navigate.parent_close, "Close folder")
  end,
  update_focused_file = { enable = true },
  filters = { custom = { "^\\.git$" } },
})

local actions = require("telescope.actions")
require("telescope").setup({
  defaults = {
    mappings = {
      i = {
        ["<C-j>"] = actions.move_selection_next,
        ["<C-k>"] = actions.move_selection_previous,
      },
    },
  },
  pickers = {
    find_files = { find_command = { "rg", "--files", "--hidden", "--glob", "!**/.git/*" } },
    live_grep = { additional_args = { "--hidden", "--glob", "!**/.git/*" } },
  },
})

---------------------------------------------------------------- Languages
if vim.fn.executable("tree-sitter") == 1 then
  require("nvim-treesitter").install({
    "ruby", "embedded_template", "go", "gomod", "gosum",
    "javascript", "typescript", "tsx", "jsdoc",
    "html", "css", "json", "yaml", "bash",
  })
end

-- Language servers, installed by steps/42-dev.sh.
for server, command in pairs({
  ruby_lsp = "ruby-lsp",
  gopls = "gopls",
  ts_ls = "typescript-language-server",
}) do
  if vim.fn.executable(command) == 1 then
    vim.lsp.enable(server)
  end
end

---------------------------------------------------------------- Keys
local function map(mode, key, action, desc)
  vim.keymap.set(mode, key, action, { silent = true, desc = desc })
end
map("n", "<Esc>", "<cmd>nohlsearch<cr>", "Clear search")
map("n", "<leader>w", "<cmd>write<cr>", "Save")
map("n", "<leader>q", "<cmd>quit<cr>", "Quit")
map("n", "<leader>|", "<cmd>vsplit<cr>", "Split right")
map("n", "<leader>-", "<cmd>split<cr>", "Split below")
map("x", "J", ":m '>+1<cr>gv=gv", "Move lines down")
map("x", "K", ":m '<-2<cr>gv=gv", "Move lines up")

map("n", "<leader>e", "<cmd>NvimTreeToggle<cr>", "File tree")

local find = require("telescope.builtin")
map("n", "<leader><leader>", find.find_files, "Find files")
map("n", "<leader>/", find.live_grep, "Search in files")
map("n", "<leader>fb", find.buffers, "Open buffers")
map("n", "<leader>fr", find.oldfiles, "Recent files")
map("n", "<leader>fw", find.grep_string, "Search word under cursor")
map("n", "<leader>fd", find.diagnostics, "Diagnostics")
map("n", "<leader>fh", find.help_tags, "Help")
map("n", "<leader>fk", find.keymaps, "Keymaps")
map("n", "<leader>f.", find.resume, "Resume last search")

-- Code. Neovim itself adds K (docs) and ]d / [d (next / previous problem).
map("n", "gd", vim.lsp.buf.definition, "Go to definition")
map("n", "gr", find.lsp_references, "References")
map("n", "<leader>r", vim.lsp.buf.rename, "Rename")
map({ "n", "x" }, "<leader>a", vim.lsp.buf.code_action, "Code action")
map("n", "<leader>fs", find.lsp_document_symbols, "Symbols in file")

-- Ctrl+J/K pick a suggestion, as in telescope, and Enter accepts it.
for key, move in pairs({ ["<C-j>"] = "<C-n>", ["<C-k>"] = "<C-p>" }) do
  vim.keymap.set("i", key, function()
    return vim.fn.pumvisible() == 1 and move or key
  end, { expr = true, desc = "Pick suggestion" })
end
vim.keymap.set("i", "<CR>", function()
  return vim.fn.complete_info({ "selected" }).selected >= 0 and "<C-y>" or "<CR>"
end, { expr = true, desc = "Accept suggestion" })

-- Ctrl+hjkl: move between splits, then on into the next herdr pane.
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  map("n", "<C-" .. key .. ">", function()
    local before = vim.api.nvim_get_current_win()
    vim.cmd.wincmd(key)
    local pane = vim.env.HERDR_PANE_ID
    if pane and vim.api.nvim_get_current_win() == before then
      vim.system({ "herdr", "pane", "focus", "--pane", pane, "--direction", direction })
    end
  end, "Move " .. direction)
end

---------------------------------------------------------------- Autocommands
local group = vim.api.nvim_create_augroup("config", {})
local function on(event, callback, pattern)
  vim.api.nvim_create_autocmd(event, { group = group, pattern = pattern, callback = callback })
end

on("FileType", function() pcall(vim.treesitter.start) end)

on("FileType", function()
  vim.opt_local.shiftwidth = 2
  vim.opt_local.tabstop = 2
end, { "javascript", "javascriptreact", "typescript", "typescriptreact", "json", "css", "html", "yaml" })

on("FileType", function() vim.opt_local.listchars = { tab = "  ", trail = "·" } end, "go")

on("FileType", function() vim.bo.autocomplete = false end, "TelescopePrompt")

-- Let accepted suggestions add their import or expand their snippet.
on("LspAttach", function(event)
  local client = vim.lsp.get_client_by_id(event.data.client_id)
  if client and client:supports_method("textDocument/completion") then
    vim.lsp.completion.enable(true, client.id, event.buf)
    vim.bo[event.buf].complete = "o"
  end
end)

-- Go: fix imports and format on save.
on("BufWritePre", function(event)
  local client = vim.lsp.get_clients({ bufnr = event.buf, name = "gopls" })[1]
  if not client then
    return
  end
  local params = vim.lsp.util.make_range_params(0, client.offset_encoding)
  params.context = { only = { "source.organizeImports" }, diagnostics = {} }
  local reply = client:request_sync("textDocument/codeAction", params, 2000, event.buf)
  for _, action in ipairs(reply and reply.result or {}) do
    if action.edit then
      vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding)
    end
  end
  vim.lsp.buf.format({ bufnr = event.buf, id = client.id, timeout_ms = 2000 })
end, "*.go")

on("TextYankPost", function() vim.hl.on_yank() end)

-- Reopen files where you left off.
on("BufReadPost", function(event)
  local line = vim.api.nvim_buf_get_mark(event.buf, '"')[1]
  if line > 0 and line <= vim.api.nvim_buf_line_count(event.buf) then
    vim.cmd('normal! g`"')
  end
end)

-- Quitting the last file should not leave the tree behind on its own.
on("QuitPre", function()
  local current, others, tree = vim.api.nvim_get_current_win(), 0, nil
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if win ~= current and vim.api.nvim_win_get_config(win).relative == "" then
      if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "NvimTree" then
        tree = win
      else
        others = others + 1
      end
    end
  end
  if tree and others == 0 then
    vim.api.nvim_win_close(tree, true)
  end
end)
