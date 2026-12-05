local M = {}

---@return string
local function plugin_root()
	local source = debug.getinfo(1, "S").source:gsub("^@", "")
	return vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(source)))
end

---@return string
function M.builtin_dir()
	return vim.fs.joinpath(plugin_root(), "headers")
end

---@param root string
---@param theme string
---@return string[]
local function collect_files(root, theme)
	local files = vim.fn.glob(vim.fs.joinpath(root, theme, "*.txt"), true, true)
	table.sort(files)
	return files
end

---@param config table
---@return table<string, string[]>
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
		local include, exclude = {}, {}

		for _, entry in ipairs(config.themes) do
			if entry.theme == theme then
				for _, name in ipairs(entry.include or {}) do
					include[name] = true
				end
				for _, name in ipairs(entry.exclude or {}) do
					exclude[name] = true
				end
			end
		end

		headers[theme] = {}

		local seen = {}

		for _, root in ipairs(roots) do
			for _, file in ipairs(collect_files(root, theme)) do
				local name = vim.fn.fnamemodify(file, ":t:r")

				if not seen[name] then
					seen[name] = true

					local selected

					if next(include) ~= nil then
						selected = include[name] == true
					else
						selected = not exclude[name]
					end

					if selected then
						table.insert(headers[theme], table.concat(vim.fn.readfile(file), "\n"))
					end
				end
			end
		end
	end

	return headers
end

return M
