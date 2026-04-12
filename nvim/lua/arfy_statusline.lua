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

_G.RecolorMode = function()
  local mode = vim.fn.mode()
  local color_map = {
    n  =        { fg = "#5599e2", bg = "#171b24" },
    i  =        { fg = "#e34f4f", bg = "#171b24" },
    R  =        { fg = "#69bfce", bg = "#171b24" },
    v  =        { fg = "#e37e4f", bg = "#171b24" },
    V  =        { fg = "#e37e4f", bg = "#171b24" },
    [""] =     { fg = "#e37e4f", bg = "#171b24" },
    c  =        { fg = "#5679e3", bg = "#171b24" },
    t  =        { fg = "#5679e3", bg = "#171b24" },
  }
  local hl = color_map[mode]
  if hl then vim.api.nvim_set_hl(0, "ModeText", hl) end
  return ""
end

_G.SetFiletype = function(filetype)
  return (filetype == nil or filetype == "") and "unknown" or filetype
end

_G.GetBranchName = function()
  local dir = vim.fn.expand("%:h")
  if vim.fn.finddir(".git", dir .. ";") == "" then return "no-git" end
  local handle = io.popen("git -C " .. vim.fn.shellescape(dir) .. " branch --show-current 2>/dev/null")
  local result = handle and handle:read("*a") or ""
  if handle then handle:close() end
  return vim.trim(result) ~= "" and vim.trim(result) or "no-branch"
end

_G.HandleColumnGap = function()
  local col = vim.fn.col(".")
  return col > 9 and "✖ " or "✖"
end

-- FUNGSI DIAGNOSTIC YANG DIPERBAIKI
_G.GetDiagnostics = function()
  -- Kita pakai buffer 0 (current buffer)
  local err = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.ERROR })
  local warn = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.WARN })
  local info = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.INFO })
  local hints = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.HINT })

  local parts = {}
  
  -- Masukkan ke array parts
  if err > 0 then table.insert(parts, "%#StDiagError# " .. err) end
  if warn > 0 then table.insert(parts, "%#StDiagWarn# " .. warn) end
  if info > 0 then table.insert(parts, "%#StDiagInfo# " .. info) end
  if hints > 0 then table.insert(parts, "%#StDiagHint# " .. hints) end

  if #parts > 0 then
    -- Tampilkan jika ada error
    return "%#Separator#" .. table.concat(parts, " ") .. "%#Separator# "
  else
    -- DEBUG MODE:
    -- Jika ingin memastikan fungsi jalan tapi tidak ada error, 
    -- ganti return "" di bawah ini menjadi: return "%#FileType# OK "
    return "" 
  end
end


vim.opt.statusline = table.concat({
  "%{%v:lua.RecolorMode()%}",

  "%#Separator#█",
  "%#ModeText#",
  "%#Separator#██",

  "%#PathText#%{expand('%:p:h:t')}",
  "%#Separator#██",
  "%#FileText#%t",
  "%#Separator#",

  "%=", -- Tengah

  -- Panggil fungsi Diagnostic di sini
  "%{%v:lua.GetDiagnostics()%}",

  "%#Separator#",
  "%#FileType#%{v:lua.SetFiletype(&filetype)}",
  "%#Separator# ",

  "%#Separator#",
  "%#BranchName#%{v:lua.GetBranchName()}",
  "%#Separator# ",

  "%#Separator#",
  "%#LineText#%2l",
  "%#Separator#█",
  "%#Separator2#%{v:lua.HandleColumnGap()}",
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
