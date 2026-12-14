local M = {}

---@class sh_header
---@field name string
---@field content string

--- Absolute path to the plugin root, captured when the module is loaded so a
--- later `:cd` does not move the built-in headers.
---@type string
local plugin_root = (function()
	local source = debug.getinfo(1, "S").source:gsub("^@", "")
	return vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(vim.fn.fnamemodify(source, ":p"))))
end)()

---@return string
function M.builtin_dir()
	return vim.fs.joinpath(plugin_root, "headers")
end

---@param root string
---@param theme string
---@return string[]
local function collect_files(root, theme)
	local dir = vim.fs.joinpath(root, theme)
	local files = {}

	for name, kind in vim.fs.dir(dir) do
		if name:match "%.txt$" and (kind == "file" or kind == "link") then
			local path = vim.fs.joinpath(dir, name)
			local stat = vim.uv.fs_stat(path)

			if stat and stat.type == "file" then
				table.insert(files, path)
			end
		end
	end

	table.sort(files)
	return files
end

---@param path string
---@return string?
local function read_header(path)
	local ok, lines = pcall(vim.fn.readfile, path)

	if not ok then
		vim.notify(("seasonal-headers: cannot read %s"):format(path), vim.log.levels.WARN)
		return nil
	end

	return table.concat(lines, "\n")
end

---@param config table
---@return table<string, sh_header[]>
function M.collect(config)
	local themes = { config.default_theme }

	for _, theme in ipairs(config.themes) do
		if not vim.tbl_contains(themes, theme.theme) then
			table.insert(themes, theme.theme)
		end
	end

	local roots = {}

	if config.user_headers_dir then
		table.insert(roots, config.user_headers_dir)
	end

	table.insert(roots, M.builtin_dir())

	local headers = {}

	for _, theme in ipairs(themes) do
		headers[theme] = {}

		local seen = {}

		for _, root in ipairs(roots) do
			for _, file in ipairs(collect_files(root, theme)) do
				local name = vim.fn.fnamemodify(file, ":t:r")

				if not seen[name] then
					local content = read_header(file)

					if content then
						seen[name] = true
						table.insert(headers[theme], { name = name, content = content })
					end
				end
			end
		end
	end

	return headers
end

--- Filter headers with the `include`/`exclude` lists of the matched rule.
--- A non-empty `include` acts as a whitelist; `exclude` is only used when
--- `include` is empty.
---@param headers sh_header[]
---@param rule? sh_theme
---@return sh_header[]
function M.filter(headers, rule)
	if not rule then
		return headers
	end

	if rule.include and #rule.include > 0 then
		local wanted = {}
		for _, name in ipairs(rule.include) do
			wanted[name] = true
		end
		return vim.tbl_filter(function(header)
			return wanted[header.name] == true
		end, headers)
	end

	if rule.exclude and #rule.exclude > 0 then
		local skipped = {}
		for _, name in ipairs(rule.exclude) do
			skipped[name] = true
		end
		return vim.tbl_filter(function(header)
			return skipped[header.name] ~= true
		end, headers)
	end

	return headers
end

return M
