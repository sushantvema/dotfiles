-- Repo-level diff review: https://github.com/sindrets/diffview.nvim
-- LazyVim has no diffview extra, so this is a plain plugin spec.
-- Gitsigns (<leader>gh*) stays the hunk-level tool; this is the repo-level one.

local function git(root, args)
  local cmd = vim.list_extend({ "git", "-C", root }, args)
  local out = vim.fn.systemlist(cmd)
  local code = vim.v.shell_error
  return out, code
end

local function git_root()
  ---@diagnostic disable-next-line: undefined-global
  local root = LazyVim.root.git()
  if root and root ~= "" then
    return vim.fs.normalize(root)
  end
  return nil
end

-- Prefer origin/HEAD (handles any default branch), then main/master.
local function default_branch(root)
  local out, code = git(root, { "symbolic-ref", "--short", "refs/remotes/origin/HEAD" })
  if code == 0 and out[1] and out[1] ~= "" then
    return (out[1]:gsub("^origin/", ""))
  end
  for _, name in ipairs({ "main", "master" }) do
    local _, ok = git(root, { "rev-parse", "--verify", "--quiet", name .. "^{commit}" })
    if ok == 0 then
      return name
    end
  end
  return nil
end

-- Run Diffview from the repo root regardless of cwd/buffer.
local function diffview(cmd, args)
  local root = git_root()
  if not root then
    vim.notify("Not inside a git repository", vim.log.levels.WARN)
    return
  end
  local root_arg = "-C" .. vim.fn.fnameescape(root)
  vim.cmd(("%s %s%s"):format(cmd, root_arg, args and (" " .. args) or ""))
end

local function vs_default(ref)
  local root = git_root()
  if not root then
    vim.notify("Not inside a git repository", vim.log.levels.WARN)
    return
  end
  local base = default_branch(root)
  if not base then
    vim.notify("Could not determine default branch (no origin/HEAD, main, or master)", vim.log.levels.WARN)
    return
  end
  diffview("DiffviewOpen", ref and ref:format(base) or base)
end

return {
  {
    "sindrets/diffview.nvim",
    cmd = {
      "DiffviewOpen",
      "DiffviewClose",
      "DiffviewToggleFiles",
      "DiffviewFocusFiles",
      "DiffviewRefresh",
      "DiffviewFileHistory",
    },
    keys = {
      {
        "<leader>gv",
        function()
          vs_default()
        end,
        desc = "Diffview: working tree vs main",
      },
      {
        "<leader>gV",
        function()
          vs_default("%s...HEAD")
        end,
        desc = "Diffview: branch commits vs main",
      },
      {
        "<leader>gH",
        function()
          diffview("DiffviewFileHistory")
        end,
        desc = "Diffview: repo file history",
      },
      {
        "<leader>gF",
        function()
          diffview("DiffviewFileHistory", "%")
        end,
        desc = "Diffview: current file history",
      },
      { "<leader>gq", "<cmd>DiffviewClose<CR>", desc = "Diffview: close" },
    },
    opts = {
      enhanced_diff_hl = true,
      use_icons = true,
      view = {
        default = { layout = "diff2_horizontal" },
      },
      file_panel = {
        listing_style = "tree",
        tree_options = { flatten_dirs = true, folder_statuses = "only_folded" },
      },
    },
  },
}
