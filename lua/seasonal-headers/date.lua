local M = {}

---@class sh_date
---@field year integer
---@field month integer
---@field day integer

---@class sh_date_bound
---@field month integer
---@field day integer

---@class sh_theme
---@field theme string
---@field month? integer
---@field day? integer
---@field from? sh_date_bound
---@field to? sh_date_bound
---@field holiday? string
---@field include? string[]
---@field exclude? string[]

--- Calculate the date of Easter via the computus method.
--- Adapted from https://github.com/folke/drop.nvim/blob/f27c147/lua/drop/util.lua
---@param year integer
---@return sh_date_bound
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

--- Number of days in a Gregorian month.
---@param year integer
---@param month integer
---@return integer
function M.days_in_month(year, month)
	if month == 2 then
		return ((year % 4 == 0 and year % 100 ~= 0) or year % 400 == 0) and 29 or 28
	end
	if month == 4 or month == 6 or month == 9 or month == 11 then
		return 30
	end
	return 31
end

--- Day of the week for a Gregorian date, 0 is Sunday.
--- Used instead of `os.time()` so the result does not depend on the local
--- time zone.
---@param year integer
---@param month integer
---@param day integer
---@return integer
local function weekday(year, month, day)
	local offsets = { 0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4 }
	if month < 3 then
		year = year - 1
	end
	return (year + math.floor(year / 4) - math.floor(year / 100) + math.floor(year / 400) + offsets[month] + day) % 7
end

--- Calculate the date of US Thanksgiving: the fourth Thursday of November.
--- Adapted from https://github.com/folke/drop.nvim/blob/f27c147/lua/drop/util.lua
---@param year integer
---@return sh_date_bound
function M.calculate_us_thanksgiving(year)
	local first_weekday = weekday(year, 11, 1)
	local days_until_thursday = (4 - first_weekday) % 7
	return { month = 11, day = 1 + days_until_thursday + 21 }
end

--- Movable holidays supported by theme rules.
---@type table<string, fun(year: integer): sh_date_bound>
M.holidays = {
	easter = M.calculate_easter,
	us_thanksgiving = M.calculate_us_thanksgiving,
}

---@param year integer
---@param bound sh_date_bound
---@return integer
local function date_key(year, bound)
	return year * 10000 + bound.month * 100 + math.min(bound.day, M.days_in_month(year, bound.month))
end

---@param bound any
---@return integer?, integer?
local function bound_month_day(bound)
	if type(bound) ~= "table" or type(bound.month) ~= "number" or type(bound.day) ~= "number" then
		return nil, nil
	end
	return bound.month, bound.day
end

--- Compute the start and end month/day of a rule for a given start year.
---@param rule sh_theme
---@param year integer
---@return sh_date_bound?, sh_date_bound?
local function rule_bounds(rule, year)
	local from_month, from_day

	if rule.holiday then
		local holiday = M.holidays[rule.holiday]
		if not holiday then
			return nil, nil
		end
		local date = holiday(year)
		from_month, from_day = date.month, date.day
	else
		from_month, from_day = bound_month_day(rule.from or rule)
	end

	local to_month, to_day = bound_month_day(rule.to)
	if not to_month then
		to_month, to_day = from_month, from_day
	end

	if not from_month or not to_month then
		return nil, nil
	end

	return { month = from_month, day = from_day }, { month = to_month, day = to_day }
end

---@param date sh_date
local function check_date(date)
	local valid = type(date) == "table"
		and type(date.year) == "number"
		and type(date.month) == "number"
		and type(date.day) == "number"
	if not valid then
		error("seasonal-headers: a date needs numeric year, month and day fields", 0)
	end
end

--- Resolve the first theme rule whose date range contains `date`.
--- Adjacent years are checked as well, so ranges may cross the new year and
--- movable holidays are evaluated for the correct year.
---@param date sh_date
---@param themes? sh_theme[]
---@return sh_theme?
function M.resolve_rule(date, themes)
	check_date(date)

	local current = date_key(date.year, date)

	for _, rule in ipairs(themes or {}) do
		if type(rule.theme) == "string" then
			for _, start_year in ipairs { date.year, date.year - 1 } do
				local from, to = rule_bounds(rule, start_year)

				if from then
					local wraps = to.month < from.month or (to.month == from.month and to.day < from.day)
					local start = date_key(start_year, from)
					local finish = date_key(start_year + (wraps and 1 or 0), to)

					if current >= start and current <= finish then
						return rule
					end
				end
			end
		end
	end

	return nil
end

--- Resolve the first theme whose date range contains `date`.
---@param date sh_date
---@param themes? sh_theme[]
---@return string?
function M.resolve(date, themes)
	local rule = M.resolve_rule(date, themes)
	return rule and rule.theme or nil
end

return M
