-- yshen-dark for lualine, picked up by the "auto" theme when the colorscheme loads.
-- The branch pill uses the same tone as the active workspace in yshell and the active tmux window.
local active = { fg = "#27211c", bg = "#796754", gui = "bold" }
local bar = { fg = "#ecdcc4", bg = "#3a332c" }
local mode = { a = active, b = bar, c = bar }

return {
	normal = mode,
	insert = mode,
	visual = mode,
	replace = mode,
	command = mode,
	terminal = mode,
	inactive = { a = { fg = "#a8967f", bg = "#3a332c" }, b = { fg = "#a8967f", bg = "#3a332c" }, c = { fg = "#a8967f", bg = "#3a332c" } },
}
