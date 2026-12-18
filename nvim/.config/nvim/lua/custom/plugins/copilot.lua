local group = vim.api.nvim_create_augroup('custom-copilot-chat-build', { clear = true })
vim.api.nvim_create_autocmd('PackChanged', {
  group = group,
  callback = function(event)
    if event.data.spec.name ~= 'CopilotChat.nvim' or (event.data.kind ~= 'install' and event.data.kind ~= 'update') then
      return
    end
    vim.system({ 'make', 'tiktoken' }, { cwd = event.data.path }, function(result)
      if result.code ~= 0 then
        vim.notify('CopilotChat build failed:\n' .. (result.stderr or result.stdout), vim.log.levels.ERROR)
      end
    end)
  end,
})

vim.pack.add {
  'https://github.com/copilotlsp-nvim/copilot-lsp',
  'https://github.com/nvim-lua/plenary.nvim',
  { src = 'https://github.com/CopilotC-Nvim/CopilotChat.nvim', version = 'main' },
}

vim.g.copilot_nes_debounce = 500

vim.pack.add({ 'https://github.com/zbirenbaum/copilot.lua' }, {
  load = function()
    local loaded = false

    local function load_copilot()
      if loaded then
        return
      end
      loaded = true

      pcall(vim.api.nvim_del_user_command, 'Copilot')
      vim.cmd.packadd 'copilot.lua'
      require('copilot').setup {
        suggestion = {
          enabled = true,
          auto_trigger = true,           -- the main fix
          hide_during_completion = false, -- keep ghost text visible with blink's menu open
          debounce = 75,
          keymap = {
            accept = false,              -- Tab handled in blink (below)
            accept_word = '<C-Right>',
            accept_line = '<C-l>',
            next = '<C-n>',              -- pick keys that don't need Alt on macOS
            prev = '<C-p>',
            dismiss = '<C-e>',
          },
        },
        panel = { enabled = false },
        nes = {
          enabled = true,
          auto_trigger = true,
          keymap = {
            accept_and_goto = '<leader>p',
            accept = false,
            dismiss = false,             -- don't hijack <Esc>
          },
        },
      }
    end

    vim.api.nvim_create_autocmd('InsertEnter', {
      once = true,
      callback = load_copilot,
    })

    vim.api.nvim_create_user_command('Copilot', function(opts)
      load_copilot()
      vim.api.nvim_cmd({ cmd = 'Copilot', args = opts.fargs, bang = opts.bang }, {})
    end, { nargs = '*', bang = true })
  end,
})

require("CopilotChat").setup({
  debug = false,
  
  -- Swap this out with the exact string you found in :CopilotChatModels
  model = "gpt-5.6-sol", 
})

local map = vim.keymap.set

-- Toggle the interactive chat sidebar
map("n", "<leader>cc", "<cmd>CopilotChatToggle<cr>", { desc = "CopilotChat - Toggle" })

-- Visual mode helpers for explaining or reviewing selections
map("v", "<leader>ce", "<cmd>CopilotChatExplain<cr>", { desc = "CopilotChat - Explain Code" })
map("v", "<leader>cr", "<cmd>CopilotChatReview<cr>", { desc = "CopilotChat - Review Code" })