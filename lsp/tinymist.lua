---@brief
---
--- https://github.com/Myriad-Dreamin/tinymist
--- An integrated language service for Typst [taɪpst]. You can also call it "微霭" [wēi ǎi] in Chinese.
---
--- Currently some of Tinymist's workspace commands are supported, namely:
--- `LspTinymistExportSvg`, `LspTinymistExportPng`, `LspTinymistExportPdf`,
--- `LspTinymistExportMarkdown`, `LspTinymistExportText`, `LspTinymistExportQuery`,
--- `LspTinymistExportAnsiHighlight`, `LspTinymistGetServerInfo`,
--- `LspTinymistGetDocumentTrace`, `LspTinymistGetWorkspaceLabels`,
--- `LspTinymistGetDocumentMetrics`, and `LspTinymistPinMain`.

---@param command_name string
---@param client vim.lsp.Client
---@param bufnr integer
---@return fun():nil run_tinymist_command, string cmd_name, string cmd_desc
local function create_tinymist_command(command_name, client, bufnr)
	local export_type = command_name:match 'tinymist%.export(%w+)'
	local info_type = command_name:match 'tinymist%.(%w+)'
	local cmd_display = export_type or info_type:gsub('^get', 'Get'):gsub('^pin', 'Pin')
	---@return nil
	local function run_tinymist_command()
		local arguments = { vim.api.nvim_buf_get_name(bufnr) }
		local title_str = export_type and ('Export ' .. cmd_display) or cmd_display
		---@type lsp.Handler
		local function handler(err, res)
			if err then
				return vim.notify(err.code .. ': ' .. err.message, vim.log.levels.ERROR)
			end
			vim.notify(vim.inspect(res), vim.log.levels.INFO)
		end
		return client:exec_cmd({
			title = title_str,
			command = command_name,
			arguments = arguments,
		}, { bufnr = bufnr }, handler)
	end
	-- Construct a readable command name/desc
	local cmd_name = export_type and ('TinymistExport' .. cmd_display) or ('Tinymist' .. cmd_display) ---@type string
	local cmd_desc = export_type and ('Export to ' .. cmd_display) or ('Get ' .. cmd_display) ---@type string
	return run_tinymist_command, cmd_name, cmd_desc
end

-- Detect multi-file Makefile Typst projects (like ttrpg-project with Makefile + main.typ)
local function detect_make_project(filepath)
	if not filepath or filepath == "" then
		return nil
	end
	local root = vim.fs.root(filepath, { "Makefile" })
	if not root then
		return nil
	end
	if vim.fn.filereadable(root .. "/main.typ") ~= 1 then
		return nil
	end
	local rel = filepath:sub(#root + 2)
	local target, pdf
	if rel:match("^chapters/atlas/") or rel:match("^data/atlas%-") or rel == "editions/atlas.typ" then
		target = "atlas-screen"
		pdf = root .. "/build/TLB-II-atlas-screen.pdf"
	elseif rel == "editions/complete.typ" then
		target = "complete-screen"
		pdf = root .. "/build/TLB-complete-screen.pdf"
	elseif rel == "booklet.typ" then
		target = "player"
		pdf = root .. "/build/TLB-I-player-booklet-A4.pdf"
	elseif rel:match("^theme/") or rel == "main.typ" then
		target = "screen"
		pdf = root .. "/build/TLB-I-player-screen.pdf"
	else
		target = "player-screen"
		pdf = root .. "/build/TLB-I-player-screen.pdf"
	end
	return { root = root, target = target, pdf = pdf }
end

local running_builds = {}

local function run_make_build(proj)
	local key = proj.root .. ":" .. proj.target
	if running_builds[key] then
		running_builds[key]:kill("sigterm")
		running_builds[key] = nil
	end
	running_builds[key] = vim.system(
		{ "make", "-C", proj.root, proj.target },
		{ text = true },
		vim.schedule_wrap(function(obj)
			running_builds[key] = nil
			if obj.code ~= 0 and obj.signal == 0 then
				local msg = (obj.stderr and obj.stderr ~= "" and obj.stderr) or obj.stdout or "Typst build failed"
				vim.notify("make " .. proj.target .. " failed:\n" .. vim.trim(msg), vim.log.levels.ERROR)
			end
		end)
	)
end

---@type vim.lsp.Config
return {
	cmd = { 'tinymist' },
	filetypes = { 'typst' },
	root_markers = { 'Makefile', '.git' },
	on_attach = function(client, bufnr)
		for _, command in ipairs {
			'tinymist.exportSvg',
			'tinymist.exportPng',
			'tinymist.exportPdf',
			-- 'tinymist.exportHtml', -- Use typst 0.13
			'tinymist.exportMarkdown',
			'tinymist.exportText',
			'tinymist.exportQuery',
			'tinymist.exportAnsiHighlight',
			'tinymist.getServerInfo',
			'tinymist.getDocumentTrace',
			'tinymist.getWorkspaceLabels',
			'tinymist.getDocumentMetrics',
			'tinymist.pinMain',
		} do
			local cmd_func, cmd_name, cmd_desc = create_tinymist_command(command, client, bufnr)
			vim.api.nvim_buf_create_user_command(bufnr, 'Lsp' .. cmd_name, cmd_func, { nargs = 0, desc = cmd_desc })
		end

		vim.keymap.set("n", "<leader>tp", function()
			client:exec_cmd({
				title = "pin",
				command = "tinymist.pinMain",
				arguments = { vim.api.nvim_buf_get_name(0) },
			}, { bufnr = bufnr })
		end, { desc = "[T]inymist [P]in", buffer = bufnr })

		vim.keymap.set("n", "<leader>tu", function()
			client:exec_cmd({
				title = "unpin",
				command = "tinymist.pinMain",
				arguments = { vim.v.null },
			}, { bufnr = bufnr })
		end, { desc = "[T]inymist [U]npin", buffer = bufnr })

		-- If inside a Makefile + main.typ project, point `:make` at the project root
		local init_proj = detect_make_project(vim.api.nvim_buf_get_name(bufnr))
		if init_proj then
			vim.bo[bufnr].makeprg = "make -C " .. vim.fn.shellescape(init_proj.root)
		end

		-- Auto build/export on save
		local build_group = vim.api.nvim_create_augroup("tinymist_auto_build_" .. bufnr, { clear = true })
		vim.api.nvim_create_autocmd("BufWritePost", {
			group = build_group,
			buffer = bufnr,
			callback = function()
				local filepath = vim.api.nvim_buf_get_name(bufnr)
				local proj = detect_make_project(filepath)
				if proj then
					run_make_build(proj)
				else
					client:exec_cmd({
						title = "export",
						command = "tinymist.exportPdf",
						arguments = { filepath },
					}, { bufnr = bufnr })
				end
			end,
		})

		-- Open pdf (opens the matching build/*.pdf in Makefile projects, or sibling .pdf otherwise)
		vim.api.nvim_buf_create_user_command(bufnr, "OpenPdf", function()
			local filepath = vim.api.nvim_buf_get_name(0)
			local proj = detect_make_project(filepath)
			local pdf_path = proj and proj.pdf or (filepath:match("%.typ$") and filepath:gsub("%.typ$", ".pdf"))
			if pdf_path then
				vim.system({ "onon", pdf_path })
			end
		end, {})

		vim.keymap.set("n", "<leader>p", ":OpenPdf<CR>", { buffer = bufnr, desc = "Open Typst PDF" })
	end,

	settings = {
		formatterMode = "typstyle",
		fontPaths = { "fonts" },
	}
}
