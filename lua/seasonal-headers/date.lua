local M = {}

---@class sh_date
---@field year integer
---@field month integer
---@field day integer

---@class sh_theme
---@field theme string
---@field month? integer
---@field day? integer
---@field from? {month: integer, day: integer}
---@field to? {month: integer, day: integer}
---@field holiday? "easter"|"us_thanksgiving"
---@field include? string[]
---@field exclude? string[]

--- Calculate the date of Easter via the computus method.
--- Adapted from https://github.com/folke/drop.nvim/blob/f27c147/lua/drop/util.lua
---@param year integer
---@return {month: integer, day: integer}
function M.calculate_easter(year)
	local a = year % 19
	local b = math.floor(year / 100)
	local c = year % 100
	local d = math.floor(b / 4)
	local e = b % 4
	local f = math.floor((b + 8) / 25)
	local g = math.floor((b - f + 1) / 3)
	local h = (19 * a + b - d - g + 15) % 30
	local i = math.floor(c / 4)
	local k = c % 4
	local l = (32 + 2 * e + 2 * i - h - k) % 7
	local m = math.floor((a + 11 * h + 22 * l) / 451)
	local month = math.floor((h + l - 7 * m + 114) / 31)
	local day = ((h + l - 7 * m + 114) % 31) + 1
	return { month = month, day = day }
end

--- Calculate the date of US Thanksgiving: the fourth Thursday of November.
--- Adapted from https://github.com/folke/drop.nvim/blob/f27c147/lua/drop/util.lua
---@param year integer
---@return {month: integer, day: integer}
function M.calculate_us_thanksgiving(year)
	local first = os.time { year = year, month = 11, day = 1 }
	local weekday = os.date("*t", first).wday
	local days_until_thursday = (5 - weekday) % 7
	local day = 1 + days_until_thursday + 21
	return { month = 11, day = day }
end

---@param date sh_date
---@return integer
local function date_key(date)
	return date.year * 10000 + date.month * 100 + date.day
end

--- Resolve the first theme whose date range contains `date`.
--- Adapted from https://github.com/folke/drop.nvim/blob/f27c147/lua/drop/config.lua
---@param date sh_date
---@param themes sh_theme[]
---@return string?
function M.resolve(date, themes)
	for _, theme in ipairs(themes or {}) do
		local from = theme.from or theme
		local to = theme.to or theme
		local from_month, from_day = from.month, from.day
		local to_month, to_day = to.month, to.day

		if theme.holiday == "easter" then
			local easter = M.calculate_easter(date.year)
			from_month, from_day = easter.month, easter.day
			to_month = to_month or from_month
			to_day = to_day or from_day
		elseif theme.holiday == "us_thanksgiving" then
			local thanksgiving = M.calculate_us_thanksgiving(date.year)
			from_month, from_day = thanksgiving.month, thanksgiving.day
			to_month = to_month or from_month
			to_day = to_day or from_day
		end

		if from_month and from_day then
			to_month = to_month or from_month
			to_day = to_day or from_day

			local from_year, to_year
			if date.month >= from_month then
				from_year = date.year
				to_year = to_month < from_month and date.year + 1 or date.year
			else
				from_year = date.year - 1
				to_year = to_month < from_month and date.year or date.year - 1
			end

			local current = date_key(date)
			local start = date_key { year = from_year, month = from_month, day = from_day }
			local finish = date_key { year = to_year, month = to_month, day = to_day }

			if current >= start and current <= finish then
				return theme.theme
			end
		end
	end
end

return M
