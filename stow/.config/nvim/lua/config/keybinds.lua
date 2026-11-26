vim.g.mapleader = " "

local function format(silent)
	local eslint = vim.lsp.get_clients({ bufnr = 0, name = "eslint" })
	if #eslint > 0 then
		vim.cmd("LspEslintFixAll")
	elseif not silent or #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/formatting" }) > 0 then
		vim.lsp.buf.format({ async = false })
	end
end

vim.keymap.set("n", "<C-s>", function()
	format(true)
	vim.cmd("update")
end, { desc = "Save" })

-- <leader> + initial of the action
vim.keymap.set("n", "<leader>f", function()
	format(false)
end, { desc = "Format" })
vim.keymap.set("n", "<leader>R", "<cmd>restart<CR>", { desc = "Restart" })
vim.keymap.set("n", "<leader>q", "<cmd>qa!<CR>", { desc = "Quit" })
vim.keymap.set("n", "<leader>r", vim.lsp.buf.rename, { desc = "Rename" })
vim.keymap.set("n", "<leader>a", vim.lsp.buf.code_action, { desc = "Code action" })
vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, { desc = "Error under cursor" })

-- <leader>y/d/p: the usual y/d/p, but through the system clipboard
vim.keymap.set({ "n", "v" }, "<leader>y", '"+y', { desc = "Yank to clipboard" })
vim.keymap.set({ "n", "v" }, "<leader>d", '"+d', { desc = "Delete to clipboard" })
vim.keymap.set({ "n", "v" }, "<leader>p", '"+p', { desc = "Paste from clipboard" })

-- g + destination. Drop the default gr* LSP maps so gr fires without waiting
for _, lhs in ipairs({ "grn", "gra", "grr", "gri", "grt", "grx" }) do
	pcall(vim.keymap.del, { "n", "x" }, lhs)
end
vim.keymap.set("n", "gd", vim.lsp.buf.definition, { desc = "Go to definition" })
vim.keymap.set("n", "gr", vim.lsp.buf.references, { desc = "Go to references" })

vim.keymap.set("n", "<Esc>", "<cmd>noh<CR>")

vim.keymap.set("n", "<C-d>", "<cmd>bdelete<CR>", { desc = "Close buffer" })
vim.keymap.set("n", "<C-j>", "<cmd>bnext<CR>", { desc = "Next buffer" })
vim.keymap.set("n", "<C-k>", "<cmd>bprev<CR>", { desc = "Previous buffer" })

vim.keymap.set("n", "<DOWN>", "ddp")
vim.keymap.set("n", "<UP>", "ddk<S-p>")

vim.keymap.set({ "n", "v" }, "<A-j>", "7j")
vim.keymap.set({ "n", "v" }, "<A-k>", "7k")
vim.keymap.set({ "n", "v" }, "<S-A-j>", "14j")
vim.keymap.set({ "n", "v" }, "<S-A-k>", "14k")
vim.keymap.set("n", "<A-a>", "ggVG", { desc = "Select all" })

-- lazygit in a floating terminal, at the git root of the current file; closes when lazygit exits
vim.keymap.set("n", "<leader>g", function()
	local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
	local width = math.floor(vim.o.columns * 0.9)
	local height = math.floor(vim.o.lines * 0.9)
	local buf = vim.api.nvim_create_buf(false, true)
	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		width = width,
		height = height,
		col = math.floor((vim.o.columns - width) / 2),
		row = math.floor((vim.o.lines - height) / 2),
		border = "single",
	})
	vim.fn.jobstart({ "lazygit" }, {
		term = true,
		cwd = root,
		on_exit = function()
			if vim.api.nvim_win_is_valid(win) then
				vim.api.nvim_win_close(win, true)
			end
			if vim.api.nvim_buf_is_valid(buf) then
				vim.api.nvim_buf_delete(buf, { force = true })
			end
			-- Reload buffers whose files lazygit changed (checkout, stash, discard...)
			vim.cmd("checktime")
		end,
	})
	vim.cmd("startinsert")
end, { desc = "Lazygit" })

vim.keymap.set("n", "(", function()
	vim.diagnostic.jump({ count = 1 })
end)

vim.keymap.set("n", ")", function()
	vim.diagnostic.jump({ count = -1 })
end)

vim.keymap.set("i", "<C-Space>", function()
	vim.lsp.completion.get()
end)

vim.keymap.set("n", "<C-c>", function()
	local qf = vim.fn.getqflist({ winid = 0 })
	if qf.winid ~= 0 then
		vim.cmd.cclose()
	else
		vim.cmd.copen()
	end
end, { desc = "Toggle quickfix" })
vim.keymap.set("n", "<C-Down>", "<cmd>cnext<CR>zz", { desc = "Next quickfix item" })
vim.keymap.set("n", "<C-Up>", "<cmd>cprev<CR>zz", { desc = "Previous quickfix item" })
