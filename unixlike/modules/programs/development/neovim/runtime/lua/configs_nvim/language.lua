local map = vim.keymap.set
local completion = require("blink.cmp")
completion.setup({
  keymap = { preset = "enter" },
  cmdline = {
    enabled = true,
    completion = { ghost_text = { enabled = true }, menu = { auto_show = true } },
  },
  completion = {
    documentation = { auto_show = true },
    ghost_text = { enabled = true },
    list = { selection = { preselect = false } },
  },
})
require("mini.pairs").setup({ modes = { insert = true, command = true } })
require("treesitter-autoinstall").setup()
require("todo-comments").setup()
require("nvim-highlight-colors").setup({ enable_var_usage = true })
require("mason").setup({ PATH = "skip" })
require("mason-tool-installer").setup({ run_on_start = false, auto_update = false })

local formatter = require("conform")
local by_filetype = { lua = { "stylua" }, sh = { "shfmt" } }
for _, filetype in ipairs({
  "css", "html", "javascript", "javascriptreact", "json", "jsonc", "less",
  "markdown", "scss", "typescript", "typescriptreact", "yaml",
}) do
  by_filetype[filetype] = { "oxfmt", "prettierd", "prettier", stop_after_first = true }
end
local formatter_options = {
  oxfmt = {
    require_cwd = true,
    cwd = require("conform.util").root_file({ ".oxfmtrc.json", ".oxfmtrc.jsonc" }),
  },
}
if vim.g.configs_fish_indent then
  by_filetype.fish = { "fish_indent" }
  formatter_options.fish_indent = { command = vim.g.configs_fish_indent }
end
formatter.setup({
  formatters_by_ft = by_filetype,
  formatters = formatter_options,
  default_format_opts = { timeout_ms = 3000, lsp_format = "fallback" },
  format_on_save = function(buffer)
    if not vim.b[buffer].disable_autoformat then
      return { timeout_ms = 500, lsp_format = "fallback" }
    end
  end,
})
vim.api.nvim_create_user_command("ToggleFormatter", function()
  vim.b.disable_autoformat = not vim.b.disable_autoformat
  vim.notify(vim.b.disable_autoformat and "Format on save disabled" or "Format on save enabled")
end, { desc = "Toggle format on save for this buffer" })
map({ "n", "x" }, "<leader>f", function()
  formatter.format()
end, { desc = "Format code" })

local capabilities = vim.lsp.protocol.make_client_capabilities()
capabilities.workspace.fileOperations = { didRename = true, willRename = true }
vim.lsp.config("*", { capabilities = completion.get_lsp_capabilities(capabilities) })
vim.lsp.config("cssls", {
  settings = {
    css = { lint = { emptyRules = "ignore" } },
    less = { lint = { emptyRules = "ignore" } },
    scss = { lint = { emptyRules = "ignore" } },
  },
})
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      hint = { enable = true, paramName = "Disable" },
      runtime = { version = "LuaJIT" },
      workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
    },
  },
})
vim.lsp.config("oxlint", { cmd = { "oxlint", "--lsp" } })
local script_settings = {
  updateImportsOnFileMove = { enabled = "always" },
  suggest = { completeFunctionCalls = true },
  inlayHints = {
    parameterNames = { enabled = "literals" },
    parameterTypes = { enabled = true },
    functionLikeReturnTypes = { enabled = true },
  },
}
vim.lsp.config("vtsls", {
  settings = {
    javascript = script_settings,
    typescript = script_settings,
    vtsls = {
      autoUseWorkspaceTsdk = true,
      enableMoveToFileCodeAction = true,
      experimental = { completion = { enableServerSideFuzzyMatch = true } },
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
    if not err and locations and locations[1] then
      vim.lsp.util.show_document(locations[1], client.offset_encoding, { focus = true })
    else
      vim.lsp.buf.implementation()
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
