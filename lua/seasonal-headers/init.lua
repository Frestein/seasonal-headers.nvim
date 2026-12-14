local date_util = require "seasonal-headers.date"
local headers_util = require "seasonal-headers.headers"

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

--- Pick an index with Neovim's PRNG so the global Lua RNG stays untouched.
---@param count integer
---@return integer
local function default_rng(count)
	return vim.fn.rand() % count + 1
end

M.defaults = {
	default_theme = "default",
	themes = default_themes,
	user_headers_dir = vim.fs.joinpath(vim.fn.stdpath "config", "headers"),
	rng = default_rng,
}

---@type table<string, sh_header[]>
M._headers = nil

---@type table?
M.options = nil

---@param headers sh_header[]
---@return string?
local function pick(headers)
	if #headers == 0 then
		return nil
	end

	local index = tonumber(M.options.rng(#headers)) or 1
	index = math.floor(index)

	if index ~= index then
		index = 1
	end

	index = math.max(1, math.min(#headers, index))

	return headers[index].content
end

---@param opts? table
---@return table
function M.setup(opts)
	opts = opts or {}

	local options = {
		default_theme = opts.default_theme or M.defaults.default_theme,
		themes = vim.deepcopy(opts.themes or M.defaults.themes),
		user_headers_dir = opts.user_headers_dir == nil and M.defaults.user_headers_dir or opts.user_headers_dir,
		rng = opts.rng or M.defaults.rng,
	}

	local headers = headers_util.collect(options)

	M.options = options
	M._headers = headers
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

	local rule = date_util.resolve_rule(date or os.date "*t", M.options.themes)
	local theme = rule and rule.theme or M.options.default_theme
	local header = pick(headers_util.filter(M._headers[theme] or {}, rule))

	if header then
		return header
	end

	if theme ~= M.options.default_theme then
		return pick(M._headers[M.options.default_theme] or {})
	end

	return nil
end

return M
