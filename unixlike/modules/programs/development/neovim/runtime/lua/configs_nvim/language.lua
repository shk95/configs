local map = vim.keymap.set
local treesitter = require("nvim-treesitter")

local function parsers_managed_by_nix()
  vim.notify("Treesitter parsers are managed by Nix")
end
local installer = require("nvim-treesitter.install")
for _, operation in ipairs({ "install", "update", "uninstall" }) do
  treesitter[operation] = parsers_managed_by_nix
  installer[operation] = parsers_managed_by_nix
end
require("treesitter-autoinstall").setup()
vim.filetype.add({ extension = { mdx = "mdx" } })
vim.treesitter.language.register("markdown", "mdx")
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("ConfigsTreesitter", { clear = true }),
  callback = function(event)
    local language = vim.treesitter.language.get_lang(event.match)
    if language and vim.treesitter.language.add(language) then
      vim.bo[event.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

local kind_icons = {}
for symbol, kinds in pairs({
  ["󰊕"] = { "Function", "Method" },
  [""] = { "Enum", "EnumMember" },
  [""] = { "Key", "Text", "Value" },
  [""] = { "Field", "Property" },
  [""] = { "Array" }, ["󰨙"] = { "Boolean" }, [""] = { "Class" },
  [""] = { "Color" }, [""] = { "Control" }, [""] = { "Collapsed" },
  ["󰏿"] = { "Constant" }, [""] = { "Constructor" }, [""] = { "Event" },
  [""] = { "File" }, [""] = { "Folder" }, [""] = { "Interface" },
  [""] = { "Keyword" }, [""] = { "Module" }, ["󰦮"] = { "Namespace" },
  [""] = { "Null" }, ["󰎠"] = { "Number" }, [""] = { "Object" },
  [""] = { "Operator" }, [""] = { "Reference" }, ["󱄽"] = { "Snippet" },
  [""] = { "String" }, ["󰆼"] = { "Struct" }, [""] = { "TypeParameter" },
  [""] = { "Unit" }, ["󰀫"] = { "Variable" },
  ["󰘦"] = { "Codeium" }, [""] = { "Supermaven" }, ["󰏚"] = { "TabNine" },
}) do
  for _, kind in ipairs(kinds) do
    kind_icons[kind] = symbol .. " "
  end
end
kind_icons.Package = kind_icons.Module

local completion = require("blink.cmp")
completion.setup({
  appearance = { kind_icons = kind_icons },
  fuzzy = { implementation = "rust", prebuilt_binaries = { download = false } },
  keymap = { preset = "enter", ["c-y"] = { "select_and_accept" } },
  cmdline = {
    enabled = true,
    keymap = { preset = "cmdline", ["<Left>"] = false, ["<Right>"] = false },
    completion = {
      ghost_text = { enabled = true },
      list = { selection = { preselect = false } },
      menu = { auto_show = function() return vim.fn.getcmdtype() == ":" end },
    },
  },
  completion = {
    accept = { auto_brackets = { enabled = true } },
    documentation = { auto_show_delay_ms = 200, auto_show = true },
    ghost_text = { enabled = vim.g.ai_cmp },
    menu = { draw = { treesitter = { "lsp" } }, border = "none" },
  },
})
require("mini.pairs").setup({ modes = { insert = true, command = true } })
require("todo-comments").setup()
vim.lsp.document_color.enable(false)
require("nvim-highlight-colors").setup({
  render = "background",
  enable_ansi = true,
  enable_hex = true,
  enable_hsl = true,
  enable_hsl_without_function = true,
  enable_rgb = true,
  enable_short_hex = true,
  enable_tailwind = false,
  enable_var_usage = true,
})
require("mason").setup({ PATH = "skip" })
require("mason-tool-installer").setup({ ensure_installed = {}, run_on_start = false, auto_update = false })

local formatter = require("conform")
local by_filetype = { lua = { "stylua" }, sh = { "shfmt" } }
for _, filetype in ipairs({
  "css", "html", "javascript", "javascriptreact", "json", "less",
  "markdown", "markdown.mdx", "scss", "typescript", "typescriptreact", "yaml",
}) do
  by_filetype[filetype] = { "oxfmt", "prettierd", "prettier", stop_after_first = true }
end
local formatter_options = {
  oxfmt = { require_cwd = true },
}
if vim.g.configs_fish_indent then
  by_filetype.fish = { "fish_indent" }
  formatter_options.fish_indent = { command = vim.g.configs_fish_indent }
end
formatter.setup({
  formatters_by_ft = by_filetype,
  formatters = formatter_options,
  default_format_opts = { timeout_ms = 3000, lsp_format = "fallback", async = false, quiet = false },
  format_on_save = function(buffer)
    if not vim.b[buffer].disable_autoformat then
      return { timeout_ms = 500, lsp_format = "fallback" }
    end
  end,
})
vim.api.nvim_create_user_command("ToggleFormatter", function()
  vim.b.disable_autoformat = not vim.b.disable_autoformat
  local disabled = vim.b.disable_autoformat
  vim.notify(
    disabled and "Formatter disabled for this buffer" or "Formatter enabled for this buffer",
    disabled and vim.log.levels.WARN or vim.log.levels.INFO
  )
end, { desc = "Toggle format on save for this buffer" })
map({ "n", "x" }, "<leader>f", function()
  formatter.format()
end, { desc = "Format code" })

local file_operations = { didRename = true, willRename = true }
local capabilities = completion.get_lsp_capabilities({ workspace = { fileOperations = file_operations } })
vim.lsp.config("*", { capabilities = capabilities })
vim.lsp.config("cssls", {
  settings = {
    css = { lint = { emptyRules = "ignore" } },
    less = { lint = { emptyRules = "ignore" } },
    scss = { lint = { emptyRules = "ignore" } },
  },
})
local lua_diagnostics = { codestyle = "None" }
for _, group in ipairs({
  "ambiguity", "await", "duplicate", "global", "luadoc", "redefined",
  "strict", "strong", "type-check", "unbalanced", "unused",
}) do
  lua_diagnostics[group] = "Opened"
end
vim.lsp.config("lua_ls", {
  single_file_support = true,
  settings = {
    Lua = {
      diagnostics = {
        disable = { "incomplete-signature-doc", "trailing-space" },
        groupFileStatus = lua_diagnostics,
        groupSeverity = { strong = "Warning", strict = "Warning" },
        unusedLocalExclude = { "_*" },
      },
      doc = { privateName = { "^_" } },
      hint = {
        arrayIndex = "Disable", enable = true, paramName = "Disable", paramType = true,
        semicolon = "Disable", setType = false,
      },
      misc = { parameters = {} },
      type = { castNumberToInteger = true },
      workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
    },
  },
})
vim.lsp.config("oxlint", { cmd = { "oxlint", "--lsp" } })
local hints = { parameterNames = { enabled = "literals" }, variableTypes = { enabled = false } }
for _, hint in ipairs({ "parameterTypes", "functionLikeReturnTypes", "enumMemberValues", "propertyDeclarationTypes" }) do
  hints[hint] = { enabled = true }
end
vim.lsp.config("vtsls", {
  on_attach = function(client)
    local tokens = client.server_capabilities.semanticTokensProvider
    if type(tokens) == "table" then
      tokens.range = false
    end
  end,
  settings = {
    complete_function_calls = true,
    typescript = {
      inlayHints = hints,
      preferences = { useAliasesForRenames = false },
      suggest = { completeFunctionCalls = true },
      updateImportsOnFileMove = { enabled = "always" },
    },
    vtsls = {
      autoUseWorkspaceTsdk = true,
      enableMoveToFileCodeAction = true,
      experimental = {
        maxInlayHintLength = 30,
        completion = { enableServerSideFuzzyMatch = true },
      },
    },
  },
})
vim.lsp.enable({ "cssls", "eslint", "glsl_analyzer", "lua_ls", "oxlint", "rust_analyzer", "tailwindcss", "vtsls" })

map("n", "gI", function()
  local buffer = vim.api.nvim_get_current_buf()
  local client = vim.lsp.get_clients({ bufnr = buffer, name = "vtsls" })[1]
  if not client then
    vim.lsp.buf.implementation()
    return
  end
  local position = vim.lsp.util.make_position_params(0, client.offset_encoding)
  client:request("workspace/executeCommand", {
    command = "typescript.goToSourceDefinition",
    arguments = { position.textDocument.uri, position.position },
  }, function(err, locations)
    if err then
      vim.notify("goToSourceDefinition: " .. err.message, vim.log.levels.ERROR)
    elseif locations and locations[1] then
      vim.lsp.util.show_document(locations[1], client.offset_encoding, { focus = true })
    else
      vim.notify("No source definition found")
    end
  end, buffer)
end, { desc = "Go to source definition or implementation" })
map("n", "K", vim.lsp.buf.hover, { desc = "Hover documentation" })
map("n", "gK", vim.lsp.buf.signature_help, { desc = "Signature help" })
map("i", "<C-k>", vim.lsp.buf.signature_help, { desc = "Signature help" })
map("n", "<C-j>", function()
  vim.diagnostic.jump({ count = 1, float = true })
end, { desc = "Next diagnostic" })
map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, { desc = "Code action" })
map("n", "<leader>cr", vim.lsp.buf.rename, { desc = "Rename symbol" })
map("n", "<leader>i", function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }), { bufnr = 0 })
end, { desc = "Toggle inlay hints" })
