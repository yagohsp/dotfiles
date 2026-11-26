vim.pack.add({
	"https://github.com/nvim-tree/nvim-web-devicons",
	"https://github.com/nvim-lualine/lualine.nvim",
})
require("lualine").setup({
	sections = {
		lualine_a = { "branch" },
		lualine_b = {},
		lualine_c = {
			{
				"buffers",
				mode = 0,
				symbols = {
					modified = " •",
					alternate_file = "",
				},
				buffers_color = {
					-- Defined by the yshen colorschemes, so the tabs follow the theme
					active = "YshenBufferActive",
					inactive = "YshenBufferInactive",
				},
			},
		},
		lualine_x = {},
		lualine_y = {},
		lualine_z = {},
	},
	inactive_sections = {
		lualine_a = {},
		lualine_b = {},
		lualine_c = { "filename" },
		lualine_x = {},
		lualine_y = {},
		lualine_z = {},
	},
})
