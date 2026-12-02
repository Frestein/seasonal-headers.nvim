local date_util = require "seasonal-headers.date"

local M = {}

---@type sh_theme[]
local default_themes = {
	{ theme = "valentines_day", month = 2, day = 14 },
	{ theme = "st_patricks_day", month = 3, day = 17 },
	{ theme = "easter", holiday = "easter" },
	{ theme = "starwars", month = 5, day = 4 },
	{ theme = "us_independence_day", month = 7, day = 4 },
	{ theme = "halloween", month = 10, day = 31 },
	{ theme = "us_thanksgiving", holiday = "us_thanksgiving" },
	{ theme = "xmas", from = { month = 12, day = 24 }, to = { month = 12, day = 25 } },
	{ theme = "snow", from = { month = 12, day = 21 }, to = { month = 3, day = 19 } },
	{ theme = "garden", from = { month = 3, day = 20 }, to = { month = 6, day = 20 } },
	{ theme = "beach", from = { month = 6, day = 21 }, to = { month = 8, day = 31 } },
}

M.defaults = {
	default_theme = "default",
	themes = default_themes,
}

---@type table<string, string[]>
M._headers = nil

---@type table?
M.options = nil

---@return string
local function plugin_root()
	local source = debug.getinfo(1, "S").source:gsub("^@", "")
	return vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(source)))
end

---@param config table
---@return table<string, string[]>
local function collect_headers(config)
	local themes = { config.default_theme }

	for _, theme in ipairs(config.themes) do
		if not vim.tbl_contains(themes, theme.theme) then
			table.insert(themes, theme.theme)
		end
	end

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

		local files = vim.fn.glob(vim.fs.joinpath(config.headers_dir, theme, "*.txt"), true, true)
		table.sort(files)

		for _, file in ipairs(files) do
			local name = vim.fn.fnamemodify(file, ":t:r")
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

	return headers
end

---@param opts? table
---@return table
function M.setup(opts)
	opts = opts or {}

	M.options = {
		default_theme = opts.default_theme or M.defaults.default_theme,
		themes = vim.deepcopy(opts.themes or M.defaults.themes),
		headers_dir = opts.headers_dir or vim.fs.joinpath(plugin_root(), "headers"),
		rng = opts.rng or math.random,
	}

	if opts.rng == nil then
		math.randomseed(os.time())
	end

	M._headers = collect_headers(M.options)
	return M
end

---@param date? sh_date
---@return string
function M.get_theme(date)
	if not M.options then
		M.setup()
	end

	return date_util.resolve(date or os.date "*t", M.options.themes) or M.options.default_theme
end

--- Return a random header for the active theme.
---@param date? sh_date
---@return string?
function M.get_header(date)
	if not M.options then
		M.setup()
	end

	local theme = M.get_theme(date)
	local headers = M._headers[theme]

	if not headers or #headers == 0 then
		headers = M._headers[M.options.default_theme] or {}
	end

	if #headers == 0 then
		return nil
	end

	local index = tonumber(M.options.rng(#headers)) or 1
	index = math.floor(index)
	index = math.max(1, math.min(#headers, index))

	return headers[index]
end

return M
