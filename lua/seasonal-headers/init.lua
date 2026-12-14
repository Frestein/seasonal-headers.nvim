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

---@param value any
---@param label string
---@param min integer
---@param max integer
local function validate_integer(value, label, min, max)
	if type(value) ~= "number" or value % 1 ~= 0 or value < min or value > max then
		error(("seasonal-headers: %s must be an integer between %d and %d"):format(label, min, max), 0)
	end
end

---@param bound any
---@param label string
local function validate_bound(bound, label)
	if type(bound) ~= "table" then
		error(("seasonal-headers: %s must be a table like { month = 12, day = 24 }"):format(label), 0)
	end

	validate_integer(bound.month, label .. ".month", 1, 12)
	validate_integer(bound.day, label .. ".day", 1, date_util.days_in_month(2024, bound.month))
end

---@param names any
---@param label string
local function validate_names(names, label)
	if type(names) ~= "table" then
		error(("seasonal-headers: %s must be a list of header names"):format(label), 0)
	end

	for index, name in ipairs(names) do
		if type(name) ~= "string" or name == "" then
			error(("seasonal-headers: %s[%d] must be a non-empty string"):format(label, index), 0)
		end
	end
end

---@param rule table
---@param index integer
local function validate_rule(rule, index)
	local label = ("themes[%d]"):format(index)

	if type(rule) ~= "table" then
		error(("seasonal-headers: %s must be a table"):format(label), 0)
	end
	if type(rule.theme) ~= "string" or rule.theme == "" then
		error(("seasonal-headers: %s.theme must be a non-empty string"):format(label), 0)
	end

	local has_single = rule.month ~= nil or rule.day ~= nil
	local has_range = rule.from ~= nil or rule.to ~= nil

	if rule.holiday ~= nil then
		if not date_util.holidays[rule.holiday] then
			error(("seasonal-headers: %s.holiday must be easter or us_thanksgiving"):format(label), 0)
		end
		if has_single then
			error(("seasonal-headers: %s cannot combine holiday with month/day"):format(label), 0)
		end
		if rule.to ~= nil then
			validate_bound(rule.to, label .. ".to")
		end
	elseif has_range then
		if rule.from == nil then
			error(("seasonal-headers: %s.from is required with to"):format(label), 0)
		end
		if has_single then
			error(("seasonal-headers: %s cannot combine from/to with month/day"):format(label), 0)
		end
		validate_bound(rule.from, label .. ".from")
		if rule.to ~= nil then
			validate_bound(rule.to, label .. ".to")
		end
	else
		if rule.month == nil or rule.day == nil then
			error(("seasonal-headers: %s needs month and day, from/to, or holiday"):format(label), 0)
		end
		validate_bound(rule, label)
	end

	if rule.include ~= nil then
		validate_names(rule.include, label .. ".include")
	end
	if rule.exclude ~= nil then
		validate_names(rule.exclude, label .. ".exclude")
	end
end

---@param opts? table
---@return table
function M.setup(opts)
	opts = opts or {}

	if type(opts) ~= "table" then
		error("seasonal-headers: opts must be a table", 0)
	end
	if opts.default_theme ~= nil and (type(opts.default_theme) ~= "string" or opts.default_theme == "") then
		error("seasonal-headers: default_theme must be a non-empty string", 0)
	end
	if opts.user_headers_dir ~= nil and opts.user_headers_dir ~= false and type(opts.user_headers_dir) ~= "string" then
		error("seasonal-headers: user_headers_dir must be a string or false", 0)
	end
	if opts.rng ~= nil and type(opts.rng) ~= "function" then
		error("seasonal-headers: rng must be a function", 0)
	end
	if opts.themes ~= nil and type(opts.themes) ~= "table" then
		error("seasonal-headers: themes must be a list", 0)
	end

	local themes = opts.themes or M.defaults.themes

	for index, rule in ipairs(themes) do
		validate_rule(rule, index)
	end

	local options = {
		default_theme = opts.default_theme or M.defaults.default_theme,
		themes = vim.deepcopy(themes),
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
