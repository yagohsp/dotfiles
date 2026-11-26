-- Visual r: substitute the selection with a live :s preview, then confirm each match starting at
-- the selection, wrapping around the end of the file back to it
local ns = vim.api.nvim_create_namespace("rename")

local function escape_lines(lines, chars, sep)
	return table.concat(vim.tbl_map(function(l)
		return vim.fn.escape(l, chars)
	end, lines), sep)
end

-- Position right after a match end ({row, col} 0-based exclusive), moved to the next line (or
-- the top) when it falls past the end of the line, so the next search can't land on the same match
local function after(pos)
	local row, col = pos[1], pos[2]
	if col >= #vim.fn.getline(row + 1) then
		row, col = row + 1 < vim.fn.line("$") and row + 1 or 0, 0
	end
	return { row + 1, col }
end

-- Ask y/n/a/q/l for each match of `pattern` from `start`, like :s///c but wrapping around
local function confirm(pattern, replacement, start)
	local total = vim.fn.searchcount({ pattern = pattern, maxcount = 0, recompute = true }).total or 0
	local saved = { search = vim.fn.getreg("/"), cmdheight = vim.o.cmdheight }
	vim.fn.setreg("/", pattern)
	vim.o.hlsearch = true
	vim.o.cmdheight = 1

	vim.api.nvim_win_set_cursor(0, start)
	local replaced, all = 0, false
	for _ = 1, total do
		local lnum, col = unpack(vim.fn.searchpos(pattern, "cw"))
		if lnum == 0 then
			break
		end
		local end_lnum, end_col = unpack(vim.fn.searchpos(pattern, "cenW"))
		local tail = vim.api.nvim_buf_set_extmark(0, ns, end_lnum - 1, end_col, {})
		local current = vim.api.nvim_buf_set_extmark(0, ns, lnum - 1, col - 1, {
			end_row = end_lnum - 1,
			end_col = end_col,
			hl_group = "IncSearch",
		})

		local answer = "y"
		if not all then
			vim.cmd("normal! zv")
			vim.cmd.redraw()
			vim.api.nvim_echo({ { ("replace with %s (y/n/a/q/l)?"):format(replacement), "Question" } }, false, {})
			local ok, key = pcall(vim.fn.getcharstr)
			answer = ok and key or "q"
			if answer == "a" then
				all, answer = true, "y"
			end
		end
		vim.api.nvim_buf_del_extmark(0, ns, current)

		if answer == "y" or answer == "l" then
			vim.cmd(("%skeeppatterns %ds/\\%%%dc%s/%s/"):format(replaced > 0 and "undojoin | " or "", lnum, col, pattern, replacement))
			replaced = replaced + 1
		end
		local pos = vim.api.nvim_buf_get_extmark_by_id(0, ns, tail, {})
		vim.api.nvim_buf_del_extmark(0, ns, tail)
		if answer ~= "y" and answer ~= "n" then
			break
		end
		vim.api.nvim_win_set_cursor(0, after(pos))
	end

	vim.api.nvim_buf_clear_namespace(0, ns, 0, -1)
	vim.fn.setreg("/", saved.search)
	vim.cmd.nohlsearch()
	vim.o.cmdheight = saved.cmdheight
	vim.api.nvim_echo({ { replaced .. " substitution" .. (replaced == 1 and "" or "s") } }, false, {})
end

vim.keymap.set("x", "r", function()
	local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })
	local pattern = [[\V]] .. escape_lines(lines, [[\/]], [[\n]])
	local original = escape_lines(lines, [[\/&~]], [[\r]])
	vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
	local start = vim.api.nvim_buf_get_mark(0, "<")

	-- :%s on the command line: 'inccommand' previews it live and highlights every match. The
	-- original text is the replacement and acts as if selected: typing or <BS> replaces it, any
	-- other key (arrows, etc.) keeps it for editing.
	local prefix = "%s/" .. pattern .. "/"
	local cmd = prefix .. original .. "/gc"
	local on_key
	on_key = vim.on_key(function(_, typed)
		-- Wait until the fed command line below is complete, then act on the first key only
		if vim.fn.mode() ~= "c" or vim.fn.getcmdline() ~= cmd or vim.fn.getcmdpos() ~= #cmd - 2 then
			return
		end
		vim.on_key(nil, on_key)
		local key = vim.fn.keytrans(typed)
		local printable = #typed > 0 and typed:byte(1) >= 32 and typed:byte(1) ~= 127 and typed:sub(1, 1) ~= "\128"
		if printable or key == "<BS>" or key == "<Del>" then
			vim.fn.setcmdline(prefix .. "/gc", #prefix + 1)
			if not printable then
				return ""
			end
		end
	end)

	-- <CR> runs our wrapping confirm instead of :s (or :s as typed, if the pattern was edited)
	vim.keymap.set("c", "<CR>", function()
		local line = vim.fn.getcmdline()
		local replacement = line:sub(#prefix + 1):match("^(.*)/[^/]*$")
		if line:sub(1, #prefix) ~= prefix or not replacement then
			return "<CR>"
		end
		vim.schedule(function()
			confirm(pattern, replacement, start)
		end)
		return "<C-c>"
	end, { expr = true })

	vim.api.nvim_create_autocmd("CmdlineLeave", {
		once = true,
		callback = vim.schedule_wrap(function()
			vim.on_key(nil, on_key)
			pcall(vim.keymap.del, "c", "<CR>")
		end),
	})
	-- "t": as if typed, so 'inccommand' previews (and highlights) right away
	vim.api.nvim_feedkeys(":" .. cmd .. vim.keycode("<Left><Left><Left>"), "nt", false)
end)
