local M = {}
local map = vim.keymap.set
local editing = require("configs_nvim.editing")

require("solarized-osaka").setup({ style = "vivid", transparent = true })
vim.cmd.colorscheme("solarized-osaka")
require("mini.icons").setup()
require("mini.icons").mock_nvim_web_devicons()
require("mini.diff").setup({
  mappings = { goto_prev = "[c", goto_next = "]c" },
  view = { overlay_style = "hunk" },
})
require("oil").setup({
  columns = { "icon", { "permissions", highlight = "Type" }, { "size", highlight = "String" },
    { "mtime", highlight = "Keyword" } },
  float = { max_width = 200, border = "rounded", win_options = { winblend = 0 } },
  keymaps = { h = { "actions.parent", mode = "n" }, q = { "actions.close", mode = "n" } },
  lsp_file_methods = { autosave_changes = true, enabled = true, timeout_ms = 1000 },
  preview_win = { update_on_cursor_moved = true },
  view_options = { show_hidden = true },
})
require("codediff").setup({
  diff = { compact = true, compact_context_lines = 8, compact_sync_folds = true },
  explorer = { width = 50, view_mode = "tree", auto_open_on_cursor = true, line_stats = { enabled = true } },
  keymaps = { view = {} },
})
require("gitlinker").setup()

local origin
function M.focus_origin()
  if origin and vim.api.nvim_win_is_valid(origin) then
    pcall(vim.api.nvim_set_current_win, origin)
  end
end

local lazygit = { enabled = vim.g.configs_lazygit_edit ~= nil }
if lazygit.enabled then
  local editor = vim.fn.shellescape(vim.g.configs_lazygit_edit)
  lazygit.configure = true
  lazygit.theme = { activeBorderColor = { fg = "WarningMsg", bold = true } }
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
  picker = { enabled = true, sources = { files = { hidden = true }, grep = { hidden = true } } },
  scroll = { enabled = false },
  statuscolumn = { enabled = true },
  words = { enabled = true },
})
local cmdline = require("tiny-cmdline")
cmdline.setup({ position = { y = "20%" } })

local diagnostics = { Error = " ", Warn = " ", Info = " ", Hint = " " }
local severity = vim.diagnostic.severity
vim.diagnostic.config({
  signs = { text = {
    [severity.ERROR] = diagnostics.Error, [severity.WARN] = diagnostics.Warn,
    [severity.INFO] = diagnostics.Info, [severity.HINT] = diagnostics.Hint,
  } },
  severity_sort = true,
  underline = true,
  update_in_insert = false,
  virtual_text = {
    prefix = "●",
    spacing = 4,
    source = "if_many",
    format = function(item)
      return ("%s (%s: %s)"):format(item.message, tostring(item.source), tostring(item.code))
    end,
  },
})

local function status_literal(text)
  return (text:gsub("%%", "%%%%"))
end

local function status_path()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" then
    return ""
  end
  local cwd = vim.uv.cwd() or vim.fn.getcwd()
  file = vim.uv.fs_realpath(file) or file
  local relative = vim.fs.relpath(vim.uv.fs_realpath(cwd) or cwd, file) or file
  local basename = vim.fs.basename(relative)
  local directory = relative:sub(1, #relative - #basename)
  local style = vim.bo.modified and "MatchParen" or "Bold"
  local name = "%#" .. style .. "#" .. status_literal(basename) .. "%#lualine_c_normal#"
  local lock = (vim.bo.readonly or not vim.bo.modifiable) and " 󰌾 " or ""
  return status_literal(directory) .. name .. lock
end

require("lualine").setup({
  options = {
    theme = "auto",
    globalstatus = true,
    disabled_filetypes = { statusline = { "dashboard", "alpha", "ministarter", "snacks_dashboard" } },
    refresh = { events = {
      "WinEnter", "BufEnter", "BufWritePost", "SessionLoadPost", "FileChangedShellPost", "VimResized",
      "Filetype", "CursorMoved", "CursorMovedI", "ModeChanged", "RecordingEnter", "RecordingLeave",
    } },
  },
  sections = {
    lualine_a = { "mode" },
    lualine_b = { "branch" },
    lualine_c = {
      {
        function() return "󱉭  " .. status_literal(vim.fs.basename(editing.root())) end,
        cond = function()
          local cwd = vim.uv.cwd() or vim.fn.getcwd()
          return editing.root() ~= (vim.uv.fs_realpath(cwd) or cwd)
        end,
        color = function() return { fg = snacks.util.color("Special") } end,
      },
      { "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
      status_path,
    },
    lualine_x = {
      {
        function() return "󰑋 " .. vim.fn.reg_recording() end,
        cond = function() return vim.fn.reg_recording() ~= "" end,
        color = function() return { fg = snacks.util.color("DiagnosticError"), gui = "bold" } end,
      },
      { "diagnostics", symbols = {
        error = diagnostics.Error, warn = diagnostics.Warn, info = diagnostics.Info, hint = diagnostics.Hint,
      } },
      {
        "diff",
        symbols = { added = " ", modified = " ", removed = " " },
        source = function()
          local stats = vim.b.gitsigns_status_dict
          if stats then
            return { added = stats.added, modified = stats.changed, removed = stats.removed }
          end
        end,
      },
    },
    lualine_y = { { "progress", separator = " ", padding = 1 } },
    lualine_z = { { "location", padding = 1 } },
  },
})

local colors = require("solarized-osaka.colors").setup()
for suffix, group in pairs({
  Active = { fg = colors.base4, bg = colors.yellow, bold = true },
  Inactive = { fg = colors.base0, bg = colors.base02 },
  ActiveEdge = { fg = colors.yellow, bg = "NONE" },
  InactiveEdge = { fg = colors.base02, bg = "NONE" },
}) do
  vim.api.nvim_set_hl(0, "ConfigsTab" .. suffix, group)
end
vim.api.nvim_set_hl(0, "TabLineFill", { bg = "NONE" })

local function tab_label(buffer)
  local name = vim.api.nvim_buf_get_name(buffer)
  local opts = vim.bo[buffer]
  if opts.buftype == "terminal" then
    return "[Terminal]", ""
  elseif opts.filetype == "oil" then
    local directory = vim.fn.fnamemodify(name:gsub("^oil://", ""), ":~")
    if vim.fn.strchars(directory) > 20 then
      directory = "…" .. vim.fn.strcharpart(directory, vim.fn.strchars(directory) - 17)
    end
    return directory, ""
  elseif name == "" then
    return "[No Name]", ""
  end
  local file = vim.fs.basename(name)
  local icon = MiniIcons.get("file", file)
  if vim.fn.strchars(file) > 20 then
    file = vim.fn.strcharpart(file, 0, 17) .. "…"
  end
  return file, icon
end

function M.tabline()
  local parts = {}
  local current = vim.api.nvim_get_current_tabpage()
  for number, tab in ipairs(vim.api.nvim_list_tabpages()) do
    local buffer = vim.api.nvim_win_get_buf(vim.api.nvim_tabpage_get_win(tab))
    local label, icon = tab_label(buffer)
    local state = tab == current and "Active" or "Inactive"
    local body = "%#ConfigsTab" .. state .. "#"
    local edge = "%#ConfigsTab" .. state .. "Edge#"
    local mark = vim.bo[buffer].modified and "[+] " or ""
    parts[#parts + 1] = table.concat({
      "%", number, "T", edge, "", body, "   ", mark, icon, " ", status_literal(label), "   ", edge, "", "%T",
    })
  end
  return table.concat(parts) .. "%#TabLineFill#"
end

vim.o.showtabline = 1
vim.o.tabline = "%!v:lua.require'configs_nvim.presentation'.tabline()"
require("incline").setup({
  window = { margin = { vertical = 0, horizontal = 1 }, zindex = 10 },
  hide = { cursorline = "smart" },
  render = function(props)
    local file = vim.api.nvim_buf_get_name(props.buf)
    local name = vim.fn.fnamemodify(file, ":t")
    if vim.bo[props.buf].modified then
      name = "[+] " .. name
    end
    local icon, group = MiniIcons.get("file", name)
    return { { icon, group = group }, " ", name }
  end,
})

for _, shortcut in ipairs({
  { ";f", "files", "Find files" },
  { ";r", "grep", "Search project" },
  { ";;", "resume", "Resume picker" },
  { ";e", "diagnostics", "Diagnostics" },
  { ";c", "lsp_incoming_calls", "Incoming calls" },
  { ";n", "notifications", "Notification history" },
  { ";h", "git_diff", "Git changes" },
  { "gd", "lsp_definitions", "Find definitions", { jump = { reuse_win = false } } },
  { "gD", "lsp_declarations", "Find declarations" },
  { "gy", "lsp_type_definitions", "Find type definitions" },
  { "gr", "lsp_references", "Find references" },
  { "<leader>cl", "lsp_config", "Language servers" },
}) do
  map("n", shortcut[1], function()
    snacks.picker[shortcut[2]](shortcut[4])
  end, { desc = shortcut[3] })
end
map("n", "\\\\", function()
  snacks.picker.buffers({
    confirm = function(picker, item)
      picker:close()
      if not item or not item.buf then
        return
      end
      local buffer = item.buf
      vim.schedule(function()
        for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
          for _, window in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
            if vim.api.nvim_win_get_buf(window) == buffer then
              vim.api.nvim_set_current_win(window)
              return
            end
          end
        end
        if vim.api.nvim_buf_is_valid(buffer) then
          vim.api.nvim_set_current_buf(buffer)
        end
      end)
    end,
  })
end, { desc = "List buffers" })
map("n", "<leader>cR", snacks.rename.rename_file, { desc = "Rename file" })
map("n", "sf", function()
  require("oil").open_float(nil, { preview = {} })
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
  local entry = require("gitsigns.cache").cache[buffer]
  if not entry then
    return
  end
  local line = vim.fn.line(".")
  local async = require("gitsigns.async")
  async.run(function()
    entry:get_blame(line)
    local revision = vim.tbl_get(entry, "blame", "entries", line)
    if not revision or not vim.api.nvim_buf_is_valid(buffer) then
      return
    end
    local commit = revision.commit.sha
    if commit:match("^0+$") then
      vim.notify("Line not committed yet", vim.log.levels.WARN)
      return
    end
    vim.cmd.tabnew()
    require("gitsigns.actions.diffthis").show(buffer, commit, revision.filename)
    async.schedule()
    pcall(vim.api.nvim_win_set_cursor, 0, { revision.orig_lnum or line, 0 })
  end)
end, { desc = "Open file from blamed commit" })
map("n", "<leader>gd", function()
  require("mini.diff").toggle_overlay()
end, { desc = "Toggle diff overlay" })
map("n", "<leader>dv", "<cmd>CodeDiff<CR>", { desc = "Open CodeDiff" })
map("n", "<leader>dh", "<cmd>CodeDiff history %<CR>", { desc = "File history" })
map("n", "<leader>dH", "<cmd>CodeDiff history<CR>", { desc = "Repository history" })

return M
