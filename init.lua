-- general opts
vim.o.number = true
vim.o.relativenumber = true
vim.o.wrap = false
vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.o.smartindent = true
vim.o.swapfile = false
vim.o.winborder = "rounded"
vim.o.signcolumn = "yes"
vim.o.undodir = os.getenv("HOME") .. "/.local/share/nvim/undodir"
vim.o.undofile = true
vim.o.scrolloff = 8
vim.o.conceallevel = 2
vim.o.concealcursor = 'nc'
vim.o.modeline = true
vim.g.mapleader = " "
vim.g.maplocalleader = ","
vim.g.have_nerd_font = true

local has_ui2, ui2 = pcall(require, 'vim._core.ui2')
if has_ui2 then
	pcall(ui2.enable)
end

-- vimtex
vim.g.vimtex_view_method = "general"
vim.g.vimtex_view_general_viewer = "onon"
vim.g.vimtex_view_general_options = "--unique @pdf"

-- packages
vim.pack.add({
	-- colors
	{ src = "https://github.com/bluz71/vim-moonfly-colors.git" },
	-- mini
	{ src = "https://github.com/nvim-mini/mini.pick.git" },
	{ src = "https://github.com/nvim-mini/mini.move.git" },
	{ src = "https://github.com/nvim-mini/mini.snippets.git" },
	{ src = "https://github.com/nvim-mini/mini.surround.git" },
	{ src = "https://github.com/nvim-mini/mini.indentscope" },
	{ src = "https://github.com/nvim-mini/mini.files.git" },
	-- lsp
	{ src = "https://github.com/neovim/nvim-lspconfig.git" },
	{ src = "https://github.com/mason-org/mason.nvim.git" },
	-- file management
	{ src = "https://github.com/stevearc/oil.nvim.git" },
	{ src = "https://github.com/lambdalisue/vim-suda.git" },
	-- misc
	{ src = "https://github.com/mcauley-penney/visual-whitespace.nvim.git" },
	{ src = "https://github.com/catgoose/nvim-colorizer.lua.git" },
	-- tex
	{ src = "https://github.com/lervag/vimtex.git" },
	-- typst
	{ src = "https://github.com/rachartier/tiny-inline-diagnostic.nvim.git" },
	-- cmp
	{
		src = "https://github.com/saghen/blink.cmp.git",
		version = "v1",
	},
	-- treesitter
	{ src = "https://github.com/nvim-treesitter/nvim-treesitter.git" },
	-- git
	{ src = "https://github.com/tpope/vim-fugitive.git" },
	-- imgpreview
	{ src = "https://github.com/Aethar01/imgpreview.nvim.git" },
	-- vertical buffer tabs
	{ src = "https://github.com/aidancz/buvvers.nvim.git" },
	-- orgmode
	{ src = "https://github.com/nvim-orgmode/orgmode.git" },
	-- projects
	{ src = "https://github.com/Aethar01/cdp.nvim.git" },
})

-- vertical buffer tabs
local buvvers = require("buvvers")
vim.keymap.set("n", "<leader>bl", buvvers.toggle, { desc = "Toggle buffer list" })
vim.keymap.set("n", "<C-j>", vim.cmd.bnext, { desc = "Next buffer" })
vim.keymap.set("n", "<C-k>", vim.cmd.bprevious, { desc = "Previous buffer" })

-- imgpreview
local imgpreview = require("imgpreview")
imgpreview.setup()
vim.keymap.set('n', '<leader>i', imgpreview.render_hovered_inline)
vim.keymap.set('n', 'U', imgpreview.render_hovered_popup)

-- colorscheme
vim.g.moonflyTerminalColors = true
vim.g.moonflyTransparent = true
vim.g.moonflyWinSeparator = 2
vim.cmd.colorscheme("moonfly")
vim.cmd.hi("statusline guibg=NONE")

-- oil
local oil = require("oil")
oil.setup({
	view_options = {
		show_hidden = true,
	},
	keymaps = {
		[""] = { "actions.close", mode = "n" },
	}
})
vim.keymap.set('n', '<leader>e', oil.open_float, { desc = "Open file browser in float" })
vim.keymap.set('n', '<leader>E', oil.open, { desc = "Open file browser" })
-- lf-style: always show a preview of the entry under the cursor (dir contents or file)
vim.api.nvim_create_autocmd("User", {
	pattern = "OilEnter",
	callback = vim.schedule_wrap(function(args)
		if vim.api.nvim_get_current_buf() == args.data.buf and oil.get_cursor_entry() then
			oil.open_preview({ vertical = true, split = "botright" })
		end
	end),
})

-- noev: filetype, queries, language server and tree-sitter parser from the checkout
local noev_dir = vim.fn.expand('~/Projects/noev')
local has_noev = vim.fn.isdirectory(noev_dir) == 1
if has_noev then
	vim.opt.rtp:append(noev_dir .. '/editors/nvim')
	vim.lsp.config('noev', {
		cmd = { noev_dir .. '/target/release/noev', 'lsp' },
	})
	vim.lsp.enable('noev')
end

-- lsp
require("mason").setup()

-- auto-install missing mason packages (e.g. on a fresh remote host),
-- skipping any whose executable is already on $PATH (e.g. system clangd)
local mason_ensure = {
	"lua-language-server", "python-lsp-server", "tinymist", "rust-analyzer",
	"fish-lsp", "clangd", "marksman",
}
local mason_registry = require("mason-registry")
mason_registry.refresh(function()
	for _, name in ipairs(mason_ensure) do
		local ok, pkg = pcall(mason_registry.get_package, name)
		if ok and not pkg:is_installed() then
			local on_path = false
			for exe in pairs(pkg.spec.bin or {}) do
				if vim.fn.executable(exe) == 1 then on_path = true end
			end
			if not on_path then pkg:install() end
		end
	end
end)
vim.lsp.config("*", {
	capabilities = require("blink.cmp").get_lsp_capabilities(),
})
vim.lsp.enable({
	'lua_ls',
	'pylsp',
	'rust_analyzer',
	'tinymist',
	'fish_lsp',
	'clangd',
	'marksman',
	'gopls',
	'astro',
	'cssls',
	'org',
})
vim.keymap.set("n", "<leader>lf", vim.lsp.buf.format, { desc = "Format buffer" })
vim.keymap.set("n", "<leader>lc", vim.lsp.buf.code_action, { desc = "Code action" })
vim.keymap.set("n", "gd", vim.lsp.buf.definition, { desc = "Go to definition" })

-- mini
local pick = require('mini.pick')
pick.setup()
vim.keymap.set('n', '<leader>f', function() pick.builtin.files({ tool = 'rg' }) end)
vim.keymap.set('n', '<leader>of', function()
	pick.builtin.cli({
	command = {
		"rg",
		"--files",
		"--glob", "!*.org_archive",
	},
}, {
	source = {
		cwd = vim.fn.expand("~/Sync/org"),
		name = "Org files",
	},
})
end)
vim.keymap.set('n', '<leader>g', function() pick.builtin.grep_live({ tool = 'rg' }) end)
vim.keymap.set('n', '<leader>bb', pick.builtin.buffers, { desc = "Find buffer" })
vim.keymap.set('n', '<leader>h', pick.builtin.help, { desc = "Find help" })
vim.api.nvim_set_hl(0, "MiniPickMatchCurrent", {
	link = "Visual",
})
require("mini.move").setup({
	mappings = {
		left = 'H',
		right = 'L',
		down = 'J',
		up = 'K',
	},
})
require("mini.snippets").setup()
require("mini.surround").setup()
-- mini.files: column browser (lf-like), edit dirs as buffers, `=` to apply changes
local files = require("mini.files")
files.setup({
	windows = { preview = true, width_preview = 50 },
	options = { permanent_delete = false },
})
vim.keymap.set("n", "-", function()
	local file = vim.api.nvim_buf_get_name(0)
	files.open(vim.uv.fs_stat(file) and file or nil)
end, { desc = "Open mini.files at current file" })
vim.keymap.set("n", "_", function() files.open(vim.fn.getcwd()) end, { desc = "Open mini.files at cwd" })
local is = require("mini.indentscope")
is.setup({
	symbol = '│',
	draw = {
		delay = 0,
		animation = is.gen_animation.none()
	}
})

-- blink
require("blink.cmp").setup({
	keymap = {
		preset = "enter",
	},
})

-- misc
vim.keymap.set('t', '<Esc>', [[<C-\><C-n>]], { noremap = true })
vim.keymap.set("n", "<C-d>", "<C-d>zz")
vim.keymap.set("n", "<C-u>", "<C-u>zz")
vim.keymap.set("n", "n", "nzzzv")
vim.keymap.set("n", "N", "Nzzzv")
vim.keymap.set({ "n", "v" }, "<leader>y", [["+y]])
vim.keymap.set("n", "<leader>Y", [["+Y]])
vim.keymap.set({ "n", "v" }, "<leader>d", [["_d]])
-- edit the config this Nvim actually loaded (under :connect that's the pushed copy)
vim.keymap.set("n", "<leader>vc", function()
	vim.cmd.edit(vim.fn.fnameescape(vim.env.MYVIMRC))
	if vim.env.NVIM_APPNAME == "nvim-remote" then
		vim.notify("Remote copy from :connect, overwritten on next connect. Edit your local config to keep changes.",
			vim.log.levels.WARN)
	end
end, { desc = "Edit config" })

-- cdp: pick a project in ~/Projects, cd into it and open oil
local cdp = require("cdp")
cdp.setup({
	picker = pick.ui_select,
	on_select = function(path) oil.open(path) end,
	abbrev = true,
})
vim.keymap.set("n", "<leader>cdp", "<cmd>Cdp<CR>", { desc = "Open project" })

-- quickfix list navigation
vim.keymap.set("n", "<C-n>", ":cnext<CR>")
vim.keymap.set("n", "<C-p>", ":cprevious<CR>")

-- vimtex forward search
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "tex" },
  callback = function()
    vim.keymap.set("n", "<localleader>v", function()
      local pdf = vim.fn.expand("%:p:r") .. ".pdf"
      local target = vim.fn.expand("%:p") .. ":" .. vim.fn.line(".") .. ":" .. vim.fn.col(".")
      vim.system({ "onon", "--unique", "--command", "synctex-forward " .. target, pdf })
    end, { buffer = true, desc = "Forward search to onon" })
  end,
})

-- suda
vim.g.suda_smart_edit = 0

-- tiny-inline-diagnostic
require("tiny-inline-diagnostic").setup({
	preset = "classic",
})

-- treesitter
local ts_parsers = { 'rust', 'lua', 'python', 'markdown' }
if has_noev then
	vim.api.nvim_create_autocmd('User', {
		pattern = 'TSUpdate',
		callback = function()
			require('nvim-treesitter.parsers').noev = {
				install_info = { path = noev_dir .. '/editors/tree-sitter-noev' },
			}
		end,
	})
	table.insert(ts_parsers, 'noev')
end
require("nvim-treesitter").install(ts_parsers)

-- nvim-orgmode
require("orgmode").setup({
	org_agenda_files = '~/Sync/org/**/*',
	org_default_notes_file = '~/Sync/org/inbox.org',
	org_capture_templates = {
		e = {
			description = "Appointment or event",
			template = "* %^{Title}\n\tSCHEDULED: %^{When}T\n\n%?",
			target = "~/Sync/org/calendar.org",
		},
		n = {
			description = "General note",
			template = "* %^{Title}\n\tCaptured: %U\n\n%?",
			target = "~/Sync/org/notes.org",
		},
		m = {
			description = "Meeting notes",
			template = [[
				* %^{Meeting title}
				  %^{When}T

				** Attendees
				- %?

				** Notes

				** Decisions

				** Action items
				- [ ]
				]],
			target = "~/Sync/org/meetings.org",
		},
		b = {
			description = "Bookmark from clipboard",
			template = "* [[%x][%^{Description}]]\n\tAdded: %U\n\n%?",
			target = "~/Sync/org/bookmarks.org",
		},
	},
})
local orgmode_group = vim.api.nvim_create_augroup("orgmode", { clear = true })
vim.api.nvim_create_autocmd(
  'FileType',
  {
    group = orgmode_group,
    pattern = 'org',
    command = 'setlocal nofoldenable'
  }
)


-- Set writing options
vim.api.nvim_create_autocmd("FileType", {
	pattern = { "markdown", "tex", "typst", "org" },
	callback = function()
		vim.opt_local.wrap = true
		vim.opt_local.spell = true
		vim.opt_local.linebreak = true
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "typst" },
	callback = function()
		vim.keymap.set("n", "<leader>mb", ":make<CR>", { buffer = true, desc = "Build Typst" })
	end
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "rust" },
	callback = function()
		vim.keymap.set("n", "<leader>mb", ":make b<CR>", { buffer = true, desc = "Build Rust" })
		vim.keymap.set("n", "<leader>mr", ":make r<CR>", { buffer = true, desc = "Run Rust" })
		vim.keymap.set("n", "<leader>mt", ":make t<CR>", { buffer = true, desc = "Test Rust" })
		vim.keymap.set("n", "<leader>mc", ":make clean<CR>", { buffer = true, desc = "Clean Rust" })
	end
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "python" },
	callback = function()
		vim.cmd("compiler pyunit")
		vim.bo.makeprg = "python"
		vim.keymap.set("n", "<leader>mr", ":make %<CR>", { buffer = true, desc = "Run Python" })
	end
})

vim.api.nvim_create_user_command("PackClean", function()
  local unused = vim.iter(vim.pack.get())
    :filter(function(p)
      return not p.active
    end)
    :map(function(p)
      return p.spec.name
    end)
    :totable()

  vim.pack.del(unused)
end, {})
