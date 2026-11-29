local set = vim.keymap.set
local M = {}

-- Parserless scratch buffers have no syntax folds. Keep them out of the
-- Treesitter fold cache so they can be wiped while a diff is open.
function M.foldexpr()
  if not vim.treesitter.get_parser(0, nil, { error = false }) then
    return 0
  end
  return vim.treesitter.foldexpr()
end

for option, value in pairs({
  cmdheight = 0,
  completeopt = "menuone,noinsert,noselect",
  cursorline = true,
  expandtab = true,
  foldlevel = 99,
  foldmethod = "expr",
  ignorecase = true,
  laststatus = 3,
  matchtime = 2,
  mouse = "",
  number = true,
  pumblend = 10,
  pumheight = 10,
  relativenumber = true,
  scrolloff = 10,
  shiftwidth = 2,
  showmatch = true,
  sidescrolloff = 8,
  signcolumn = "yes",
  smartcase = true,
  smartindent = true,
  softtabstop = 2,
  splitbelow = true,
  splitright = true,
  swapfile = false,
  tabstop = 2,
  termguicolors = true,
  timeoutlen = 500,
  title = true,
  ttimeoutlen = 0,
  undofile = true,
  updatetime = 300,
  winborder = "rounded",
  wildmode = "longest:full,full",
  wrap = false,
  writebackup = false,
}) do
  vim.opt[option] = value
end
vim.opt.undodir = vim.fs.joinpath(vim.fn.stdpath("state"), "undo")
vim.fn.mkdir(vim.o.undodir, "p")
vim.opt.clipboard:append("unnamedplus")
vim.opt.fillchars:append({ diff = "╱" })
vim.o.guicursor = table.concat({
  "n-v-c:block", "i-ci-ve:ver25", "r-cr:hor20", "o:hor50",
  "a:blinkwait700-blinkoff400-blinkon250-Cursor/lCursor",
  "sm:block-blinkwait175-blinkoff150-blinkon175",
}, ",")
vim.opt.iskeyword:append("-")
vim.opt.path:append("**")
vim.opt.wildignore:append({ "*/node_modules/*", "*.o", "*.obj", "*.pyc", "*.class", "*.jar" })
vim.filetype.add({ extension = { mjml = "html" } })
vim.g.netrw_keepdir = 0
vim.g.netrw_localcopydircmd = "cp -r"

local messages = {}
for target, events in pairs({
  cmd = { "empty", "confirm", "completion", "search_cmd", "search_count", "wildlist", "typed_cmd" },
  msg = { "", "bufwrite", "echo", "echomsg", "quickfix", "shell_ret", "undo", "wmsg" },
  pager = { "emsg", "echoerr", "list_cmd", "lua_error", "lua_print", "progress", "rpc_error", "shell_cmd",
    "shell_err", "shell_out", "verbose" },
}) do
  for _, event in ipairs(events) do
    messages[event] = target
  end
end
require("vim._core.ui2").enable({
  enable = true,
  msg = {
    targets = messages,
    cmd = { height = 0.5 },
    dialog = { height = 0.5 },
    msg = { height = 0.3, timeout = 5000 },
    pager = { height = 0.5 },
  },
})

local editing = vim.api.nvim_create_augroup("ConfigsEditing", { clear = true })
vim.api.nvim_create_autocmd("TextYankPost", {
  group = editing,
  callback = function()
    vim.hl.on_yank()
  end,
})
vim.api.nvim_create_autocmd({ "VimEnter", "WinEnter", "BufWinEnter", "WinLeave" }, {
  group = editing,
  callback = function(event)
    vim.wo.cursorline = event.event ~= "WinLeave"
  end,
})
vim.api.nvim_create_autocmd("InsertLeave", {
  group = editing,
  callback = function()
    vim.o.paste = false
  end,
})

set("n", "x", '"_x')
set("n", "dw", 'vb"_d')
for _, motion in ipairs({ "c", "C", "d", "D" }) do
  set({ "n", "x" }, "<leader>" .. motion, '"_' .. motion)
end
set({ "n", "x" }, "<leader>p", '"0p')
set("n", "<leader>P", '"0P')
for key, action in pairs({
  ["+"] = "<C-a>",
  ["-"] = "<C-x>",
  ["<C-a>"] = "ggVG",
  ["<C-m>"] = "<C-i>",
  ["<leader>o"] = "o<Esc>^Da",
  ["<leader>O"] = "O<Esc>^Da",
  ["<Tab>"] = "<cmd>tabnext<CR>",
  ["<S-Tab>"] = "<cmd>tabprevious<CR>",
  ss = "<cmd>split<CR>",
  sv = "<cmd>vsplit<CR>",
  te = "<cmd>tabedit<CR>",
}) do
  set("n", key, action)
end
for _, direction in ipairs({ "h", "j", "k", "l" }) do
  set("n", "s" .. direction, "<C-w>" .. direction)
end

local root_markers = { ".git", "lua", "package.json", "Makefile", "Cargo.toml", "go.mod", "pyproject.toml" }
function M.root()
  local cwd = vim.uv.cwd() or vim.fn.getcwd()
  local buffer = vim.api.nvim_buf_get_name(0)
  local start = vim.fs.dirname(buffer ~= "" and buffer or cwd)
  local root = vim.fs.root(start or cwd, root_markers) or cwd
  return vim.uv.fs_realpath(root) or root
end

for _, path in ipairs({ { "<leader>yf", ":." }, { "<leader>yp", ":p" } }) do
  set("n", path[1], function()
    local location = vim.fn.expand("%" .. path[2]) .. "#L" .. vim.fn.line(".")
    vim.fn.setreg("+", location)
    vim.notify("Yanked: " .. location)
  end, { desc = "Copy file location" })
end

set("x", "<leader>cc", function()
  local path = vim.api.nvim_buf_get_name(0)
  local first, last = vim.fn.line("v"), vim.fn.line(".")
  vim.cmd.normal({ args = { vim.keycode("<Esc>") }, bang = true })
  if path == "" then
    vim.notify("Buffer has no file name", vim.log.levels.WARN)
    return
  end
  local top = math.min(first, last)
  local selection = vim.api.nvim_buf_get_lines(0, top - 1, math.max(first, last), false)
  local file = vim.fs.relpath(M.root(), path) or vim.fn.fnamemodify(path, ":.")
  local ft = vim.bo.filetype
  local lang = ({ javascript = "js", javascriptreact = "jsx", typescript = "ts", typescriptreact = "tsx" })[ft] or ft
  local header = ('```%s filename="%s" line=%d'):format(lang, file, top)
  vim.fn.setreg("+", header .. "\n" .. table.concat(selection, "\n") .. "\n```")
  vim.notify(("Copied %d lines as codeblock"):format(#selection))
end, { desc = "Copy selection as Markdown" })

set("n", "<leader>j", function()
  local root = M.root()
  local package = vim.fs.joinpath(root, "package.json")
  local stat = vim.uv.fs_stat(package)
  if not stat or stat.type ~= "file" then
    vim.notify("package.json not found in project root: " .. root, vim.log.levels.WARN)
    return
  end
  local buffer = vim.fn.bufadd(package)
  vim.fn.bufload(buffer)
  local width = math.max(1, math.floor(vim.o.columns * 0.8))
  local height = math.max(1, math.floor(vim.o.lines * 0.8))
  local window = vim.api.nvim_open_win(buffer, true, {
    relative = "editor",
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = height,
    title = " package.json ",
    title_pos = "center",
    style = "minimal",
    border = "rounded",
  })
  vim.wo[window].winblend = 0
  vim.wo[window].cursorline = true
  vim.api.nvim_create_autocmd("WinClosed", {
    group = editing,
    pattern = tostring(window),
    once = true,
    callback = function()
      for _, key in ipairs({ "q", "<Esc>" }) do
        pcall(vim.keymap.del, "n", key, { buffer = buffer })
      end
    end,
  })
  for _, key in ipairs({ "q", "<Esc>" }) do
    set("n", key, "<cmd>close<CR>", { buffer = buffer, desc = "Close package.json preview" })
  end
end, { desc = "Preview project package.json" })

set("n", "<leader>bd", function()
  local visible = {}
  for _, window in ipairs(vim.api.nvim_list_wins()) do
    visible[vim.api.nvim_win_get_buf(window)] = true
  end
  local deleted, unsaved = 0, 0
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buffer].buflisted and not visible[buffer] then
      if vim.bo[buffer].modified then
        unsaved = unsaved + 1
      else
        vim.api.nvim_buf_delete(buffer, {})
        deleted = deleted + 1
      end
    end
  end
  local message = ("Deleted %d hidden buffer%s"):format(deleted, deleted == 1 and "" or "s")
  if unsaved > 0 then
    message = message .. (" (%d skipped, unsaved changes)"):format(unsaved)
  end
  vim.notify(message)
end, { desc = "Close hidden unmodified buffers" })

return M
