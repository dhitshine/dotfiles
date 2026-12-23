local highlights = {
  Normal          = { fg = "#f4f4f4",     bg = "#101319" },
  Separator       = { fg = "#171b24",     bg = "#101319" },
  Separator2      = { fg = "#3a435a",     bg = "#171b24" },
  ModeText        = { fg = "#956dca",     bg = "#171b24" },
  PathText        = { fg = "#956dca",     bg = "#171b24" },
  FileText        = { fg = "#f4f3ee",     bg = "#171b24" },
  FileType        = { fg = "#e37e4f",     bg = "#171b24" },
  BranchName      = { fg = "#69bfce",     bg = "#171b24" },
  LineText        = { fg = "#e34f4f",     bg = "#171b24" },
  ColumnText      = { fg = "#5679e3",     bg = "#171b24" },
  PercentageText  = { fg = "#5599e2",     bg = "#171b24" },
  TotalLineText   = { fg = "#956dca",     bg = "#171b24" },

  -- WARNA DIAGNOSTIC (Saya sesuaikan agar kontras)
  -- Menggunakan prefix 'St' agar tidak bentrok dengan tema bawaan
  StDiagError     = { fg = "#e06c75",     bg = "#171b24" }, -- Merah
  StDiagWarn      = { fg = "#e5c07b",     bg = "#171b24" }, -- Kuning/Orange
  StDiagInfo      = { fg = "#61afef",     bg = "#171b24" }, -- Biru
  StDiagHint      = { fg = "#98c379",     bg = "#171b24" }, -- Hijau
}

for group, opts in pairs(highlights) do
  vim.api.nvim_set_hl(0, group, opts)
end

local git_branches = {}

local function update_branch(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  if not vim.api.nvim_buf_is_valid(bufnr) then return end
  local file_path = vim.api.nvim_buf_get_name(bufnr)
  if file_path == "" then
    git_branches[bufnr] = " no repo"
    return
  end
  local dir = vim.fs.dirname(file_path)
  if not dir or dir == "" then
    git_branches[bufnr] = " no repo"
    return
  end

  local buftype = vim.bo[bufnr].buftype
  if buftype ~= "" then
    git_branches[bufnr] = ""
    return
  end

  local git_dir = vim.fs.find(".git", { path = dir, upward = true })[1]
  if not git_dir then
    git_branches[bufnr] = " no repo"
    return
  end

  local cmd = { "git", "-C", dir, "branch", "--show-current" }
  vim.fn.jobstart(cmd, {
    stdout_buffered = true,
    on_stdout = function(_, data)
      if data and data[1] and data[1] ~= "" then
        git_branches[bufnr] = " " .. vim.trim(data[1])
      else
        git_branches[bufnr] = "no-branch"
      end
    end,
    on_stderr = function()
      git_branches[bufnr] = " no repo"
    end,
    on_exit = function(_, code)
      if code ~= 0 then
        git_branches[bufnr] = " no repo"
      end
      vim.cmd("redrawstatus")
    end,
  })
end

vim.api.nvim_create_autocmd({ "BufEnter", "FocusGained", "BufWritePost" }, {
  group = vim.api.nvim_create_augroup("ArfyGitBranch", { clear = true }),
  callback = function(args)
    update_branch(args.buf)
  end,
})

vim.api.nvim_create_autocmd("BufDelete", {
  group = vim.api.nvim_create_augroup("ArfyGitBranchCleanup", { clear = true }),
  callback = function(args)
    git_branches[args.buf] = nil
  end,
})

_G.arfy_statusline = {
  recolor_mode = function()
    local mode = vim.fn.mode()
    local color_map = {
      n  =        { fg = "#5599e2", bg = "#171b24" },
      i  =        { fg = "#e34f4f", bg = "#171b24" },
      R  =        { fg = "#69bfce", bg = "#171b24" },
      v  =        { fg = "#e37e4f", bg = "#171b24" },
      V  =        { fg = "#e37e4f", bg = "#171b24" },
      [" "] =     { fg = "#e37e4f", bg = "#171b24" },
      c  =        { fg = "#5679e3", bg = "#171b24" },
      t  =        { fg = "#5679e3", bg = "#171b24" },
    }
    local hl = color_map[mode]
    if hl then vim.api.nvim_set_hl(0, "ModeText", hl) end
    return ""
  end,

  set_filetype = function(filetype)
    return (filetype == nil or filetype == "") and "unknown" or filetype
  end,

  get_branch_name = function()
    local bufnr = vim.api.nvim_get_current_buf()
    local gitsigns_dict = vim.b[bufnr] and vim.b[bufnr].gitsigns_status_dict
    if gitsigns_dict and gitsigns_dict.head and gitsigns_dict.head ~= "" then
      return " " .. gitsigns_dict.head
    end
    local branch = git_branches[bufnr]
    if not branch then
      update_branch(bufnr)
      return "loading..."
    end
    return branch
  end,

  handle_column_gap = function()
    local col = vim.fn.col(".")
    return col > 9 and "✖ " or "✖"
  end,

  get_diagnostics = function()
    local counts = vim.diagnostic.count(0)
    local err = counts[vim.diagnostic.severity.ERROR] or 0
    local warn = counts[vim.diagnostic.severity.WARN] or 0
    local info = counts[vim.diagnostic.severity.INFO] or 0
    local hints = counts[vim.diagnostic.severity.HINT] or 0

    local parts = {}
    if err > 0 then table.insert(parts, "%#StDiagError# " .. err) end
    if warn > 0 then table.insert(parts, "%#StDiagWarn# " .. warn) end
    if info > 0 then table.insert(parts, "%#StDiagInfo# " .. info) end
    if hints > 0 then table.insert(parts, "%#StDiagHint# " .. hints) end

    if #parts > 0 then
      return "%#Separator#" .. table.concat(parts, " ") .. "%#Separator# "
    else
      return ""
    end
  end,
}

vim.opt.statusline = table.concat({
  "%{%v:lua.arfy_statusline.recolor_mode()%}",

  "%#Separator#█",
  "%#ModeText#",
  "%#Separator#██",

  "%#PathText#%{expand('%:p:h:t')}",
  "%#Separator#██",
  "%#FileText#%t",
  "%#Separator#",

  "%=", -- Tengah

  -- Panggil fungsi Diagnostic di sini
  "%{%v:lua.arfy_statusline.get_diagnostics()%}",

  "%#Separator#",
  "%#FileType#%{v:lua.arfy_statusline.set_filetype(&filetype)}",
  "%#Separator# ",

  "%#Separator#",
  "%#BranchName#%{v:lua.arfy_statusline.get_branch_name()}",
  "%#Separator# ",

  "%#Separator#",
  "%#LineText#%2l",
  "%#Separator#█",
  "%#Separator2#%{v:lua.arfy_statusline.handle_column_gap()}",
  "%#ColumnText#%2c",

  "%#Separator2#",
  "%#Separator#██",
  "%#PercentageText#%p%%",
  "%#Separator#█",
  "%#Separator2#",
  "%#Separator#█",
  "%#TotalLineText#%L",
  "%#Separator#█",
})
