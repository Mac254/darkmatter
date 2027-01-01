return {
  { import = "lazyvim.plugins.extras.ai.claudecode" },
  {
    "coder/claudecode.nvim",
    cmd = {
      "ClaudeCode",
      "ClaudeCodeAdd",
      "ClaudeCodeDiffAccept",
      "ClaudeCodeDiffDeny",
      "ClaudeCodeFocus",
      "ClaudeCodeSend",
    },
    opts = {
      terminal_cmd = "claude --permission-mode auto",
      terminal = { split_side = "right", split_width_percentage = 0.35 },
    },
  },
}
