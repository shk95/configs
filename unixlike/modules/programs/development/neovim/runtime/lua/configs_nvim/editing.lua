local set = vim.keymap.set

for option, value in pairs({
  clipboard = "unnamedplus",
  completeopt = "menu,menuone,noselect",
  cursorline = true,
  expandtab = true,
  foldexpr = "v:lua.vim.treesitter.foldexpr()",
  foldlevel = 99,
  foldmethod = "expr",
  ignorecase = true,
  laststatus = 3,
  mouse = "",
  number = true,
  pumblend = 10,
  pumheight = 10,
  relativenumber = true,
  scrolloff = 10,
  shiftwidth = 2,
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
  undofile = true,
  updatetime = 300,
  winborder = "rounded",
  wrap = false,
  writebackup = false,
}) do
  vim.opt[option] = value
end
vim.opt.undodir = vim.fs.joinpath(vim.fn.stdpath("state"), "undo")
vim.fn.mkdir(vim.o.undodir, "p")
vim.opt.iskeyword:append("-")
vim.opt.path:append("**")
vim.opt.wildignore:append({ "*/node_modules/*", "*.o", "*.obj", "*.pyc", "*.class", "*.jar" })
vim.filetype.add({ extension = { mjml = "html" } })

local editing = vim.api.nvim_create_augroup("ConfigsEditing", { clear = true })
vim.api.nvim_create_autocmd("TextYankPost", {
  group = editing,
  callback = function()
    vim.hl.on_yank({ timeout = 180 })
  end,
})
vim.api.nvim_create_autocmd({ "WinEnter", "BufWinEnter", "WinLeave" }, {
  group = editing,
  callback = function(event)
    vim.wo.cursorline = event.event ~= "WinLeave" and vim.bo.buftype == ""
  end,
})
vim.api.nvim_create_autocmd("InsertLeave", {
  group = editing,
  callback = function()
    vim.wo.cursorline = vim.bo.buftype == ""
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

local function named_buffer()
  local file = vim.api.nvim_buf_get_name(0)
  if file ~= "" then
    return file
  end
  vim.notify("The current buffer has no file", vim.log.levels.WARN)
end

for _, path in ipairs({ { "<leader>yf", ":." }, { "<leader>yp", ":p" } }) do
  set("n", path[1], function()
    local file = named_buffer()
    if file then
      local location = ("%s:%d"):format(vim.fn.fnamemodify(file, path[2]), vim.fn.line("."))
      vim.fn.setreg("+", location)
      vim.notify(location)
    end
  end, { desc = "Copy file location" })
end

set("x", "<leader>cc", function()
  local anchor = vim.fn.getpos("v")
  local cursor = vim.fn.getpos(".")
  local lines = vim.fn.getregion(anchor, cursor, { type = vim.fn.mode(), exclusive = vim.o.selection == "exclusive" })
  local label = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":.")
  local lang = ({ javascriptreact = "jsx", typescriptreact = "tsx", sh = "bash" })[vim.bo.filetype] or vim.bo.filetype
  local longest_fence = 2
  for fence in table.concat(lines, "\n"):gmatch("`+") do
    longest_fence = math.max(longest_fence, #fence)
  end
  local fence = string.rep("`", longest_fence + 1)
  local heading = ("%s:%d"):format(label, math.min(anchor[2], cursor[2]))
  local block = { heading, "", fence .. lang }
  vim.list_extend(block, lines)
  block[#block + 1] = fence
  vim.fn.setreg("+", table.concat(block, "\n"))
end, { desc = "Copy selection as Markdown" })

set("n", "<leader>j", function()
  local package = vim.fs.find("package.json", {
    upward = true,
    path = vim.fs.dirname(vim.api.nvim_buf_get_name(0)) or vim.uv.cwd(),
  })[1]
  if not package then
    vim.notify("No package.json found", vim.log.levels.INFO)
    return
  end
  local buffer = vim.fn.bufadd(package)
  vim.fn.bufload(buffer)
  local width = math.max(1, math.min(vim.o.columns - 4, 86))
  local height = math.max(1, math.min(vim.o.lines - 6, vim.api.nvim_buf_line_count(buffer)))
  local window = vim.api.nvim_open_win(buffer, true, {
    relative = "editor",
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = height,
    title = " package.json ",
    style = "minimal",
    border = "rounded",
  })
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
end, { desc = "Preview nearest package.json" })

set("n", "<leader>bd", function()
  local visible = {}
  for _, window in ipairs(vim.api.nvim_list_wins()) do
    visible[vim.api.nvim_win_get_buf(window)] = true
  end
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buffer].buflisted and not vim.bo[buffer].modified and not visible[buffer] then
      vim.api.nvim_buf_delete(buffer, {})
    end
  end
end, { desc = "Close hidden unmodified buffers" })
