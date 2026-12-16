-- Keep Neovim-specific libraries scoped to this configuration.
return {
	cmd = { "lua-language-server" },
	filetypes = { "lua" },
	root_markers = {
		".luarc.json", ".luarc.jsonc", ".luacheckrc",
		".stylua.toml", "stylua.toml", "selene.toml", "selene.yml", ".git",
	},
	on_init = function(client)
		local root = client.config.root_dir
		local config = vim.fn.stdpath("config")
		if not root or vim.uv.fs_realpath(root) ~= vim.uv.fs_realpath(config) then
			return
		end
		client.config.settings = vim.tbl_deep_extend("force", client.config.settings or {}, {
			Lua = {
				runtime = { version = "LuaJIT" },
				workspace = {
					checkThirdParty = false,
					library = vim.api.nvim_get_runtime_file("", true),
				},
			},
		})
	end,
}
