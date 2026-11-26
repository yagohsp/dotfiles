-- yshen-light for lualine, picked up by the "auto" theme when the colorscheme loads.
-- The branch pill uses the same tone as the active workspace in yshell and the active tmux window.
local active = { fg = "#3d352d", bg = "#bc9e96", gui = "bold" }
local bar = { fg = "#3d352d", bg = "#d7c3b1" }
local mode = { a = active, b = bar, c = bar }

return {
	normal = mode,
	insert = mode,
	visual = mode,
	replace = mode,
	command = mode,
	terminal = mode,
	inactive = { a = { fg = "#564d46", bg = "#d7c3b1" }, b = { fg = "#564d46", bg = "#d7c3b1" }, c = { fg = "#564d46", bg = "#d7c3b1" } },
}
