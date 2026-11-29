local M = {}
local map = vim.keymap.set

require("solarized-osaka").setup({ transparent = true })
vim.cmd.colorscheme("solarized-osaka")
require("mini.icons").setup()
require("mini.icons").mock_nvim_web_devicons()
require("mini.diff").setup({ view = { style = "sign", overlay_style = "hunk" } })
require("oil").setup({ default_file_explorer = true, view_options = { show_hidden = true } })
require("codediff").setup()
require("gitlinker").setup()

local origin
function M.focus_origin()
  if origin and vim.api.nvim_win_is_valid(origin) then
    vim.api.nvim_set_current_win(origin)
  end
  origin = nil
end

local lazygit = { enabled = vim.g.configs_lazygit_edit ~= nil }
if lazygit.enabled then
  local editor = vim.fn.shellescape(vim.g.configs_lazygit_edit)
  lazygit.config = {
    os = {
      edit = editor .. " {{filename}}",
      editAtLine = editor .. " {{filename}} {{line}}",
    },
  }
end

local snacks = require("snacks")
snacks.setup({
  indent = { enabled = true },
  lazygit = lazygit,
  notifier = { enabled = true },
  picker = { enabled = true },
  scroll = { enabled = true },
  statuscolumn = { enabled = true },
  words = { enabled = true },
})
local cmdline = require("tiny-cmdline")
cmdline.setup({ position = { y = "40%" }, on_reposition = cmdline.adapters.blink })

require("lualine").setup({
  options = { disabled_filetypes = { statusline = { "snacks_picker_input", "snacks_dashboard" } }, globalstatus = true },
  sections = {
    lualine_a = { "mode" },
    lualine_b = { "branch", "diff", "diagnostics" },
    lualine_c = { { "filename", path = 1 } },
    lualine_x = { "encoding", "fileformat", "filetype" },
    lualine_y = { "progress" },
    lualine_z = { "location" },
  },
  tabline = { lualine_a = { { "tabs", mode = 2 } } },
})
require("incline").setup({
  hide = { focused_win = true },
  render = function(props)
    local file = vim.api.nvim_buf_get_name(props.buf)
    if file == "" or vim.bo[props.buf].buftype ~= "" then
      return
    end
    local name = vim.fs.basename(file)
    local icon, group = MiniIcons.get("file", name)
    return { { icon .. " ", group = group }, name, vim.bo[props.buf].modified and " [+]" or "" }
  end,
})

for _, shortcut in ipairs({
  { ";f", "files", "Find files" },
  { ";r", "grep", "Search project" },
  { ";;", "resume", "Resume picker" },
  { "\\\\", "buffers", "Open buffers" },
  { ";e", "diagnostics", "Diagnostics" },
  { ";c", "lsp_incoming_calls", "Incoming calls" },
  { ";n", "notifications", "Notification history" },
  { ";h", "git_diff", "Git changes" },
  { "gd", "lsp_definitions", "Find definitions" },
  { "gD", "lsp_declarations", "Find declarations" },
  { "gy", "lsp_type_definitions", "Find type definitions" },
  { "gr", "lsp_references", "Find references" },
  { "<leader>cl", "lsp_config", "Language servers" },
}) do
  map("n", shortcut[1], function()
    snacks.picker[shortcut[2]]()
  end, { desc = shortcut[3] })
end
map("n", "<leader>cR", snacks.rename.rename_file, { desc = "Rename file" })
map("n", "sf", function()
  require("oil").toggle_float()
end, { desc = "Toggle file explorer" })
for _, jump in ipairs({ { "[[", -1 }, { "]]", 1 } }) do
  map("n", jump[1], function()
    snacks.words.jump(vim.v.count1 * jump[2])
  end, { desc = "Jump between references" })
end
if lazygit.enabled then
  map("n", ";g", function()
    origin = vim.api.nvim_get_current_win()
    snacks.lazygit.open()
  end, { desc = "Open Lazygit" })
end

local signs = require("gitsigns")
signs.setup()
map("n", "<leader>gb", signs.blame_line, { desc = "Blame line" })
map("n", "<leader>gB", signs.blame, { desc = "Blame buffer" })
map("n", "<leader>gs", function()
  if next(signs.get_hunks() or {}) ~= nil then
    signs.stage_buffer()
  else
    signs.reset_buffer_index()
  end
end, { desc = "Toggle staging file" })
map("n", "<leader>gh", signs.stage_hunk, { desc = "Stage or unstage hunk" })
map("n", "<leader>go", function()
  local buffer = vim.api.nvim_get_current_buf()
  local path = vim.api.nvim_buf_get_name(buffer)
  if path == "" then
    return
  end
  local line = vim.fn.line(".")
  vim.system({
    "git", "-C", vim.fs.dirname(path), "blame", "--porcelain", "-L", ("%d,%d"):format(line, line),
    "--", vim.fs.basename(path),
  }, { text = true }, vim.schedule_wrap(function(result)
    local commit = result.code == 0 and result.stdout:match("^(%x+) ")
    if not commit or commit:match("^0+$") then
      vim.notify("No commit found for this line", vim.log.levels.INFO)
    elseif vim.api.nvim_buf_is_valid(buffer) then
      vim.api.nvim_buf_call(buffer, function()
        signs.diffthis(commit)
      end)
    end
  end))
end, { desc = "Compare file with blamed commit" })
map("n", "<leader>gd", function()
  require("mini.diff").toggle_overlay()
end, { desc = "Toggle diff overlay" })
map("n", "<leader>dv", "<cmd>CodeDiff<CR>", { desc = "Open CodeDiff" })
map("n", "<leader>dh", "<cmd>CodeDiff history %<CR>", { desc = "File history" })
map("n", "<leader>dH", "<cmd>CodeDiff history<CR>", { desc = "Repository history" })

return M
