package.path = "./lua/?.lua;./lua/?/init.lua;" .. package.path

local date_util = require "seasonal-headers.date"
local headers = require "seasonal-headers"

local function eq(actual, expected, message)
	if actual ~= expected then
		error(("%s: expected %s, got %s"):format(message, tostring(expected), tostring(actual)), 2)
	end
end

local easter = date_util.calculate_easter(2026)
eq(easter.month, 4, "easter month")
eq(easter.day, 5, "easter day")

local thanksgiving = date_util.calculate_us_thanksgiving(2026)
eq(thanksgiving.month, 11, "thanksgiving month")
eq(thanksgiving.day, 26, "thanksgiving day")

local themes = vim.deepcopy(headers.defaults.themes)
local snapshot = vim.inspect(themes)

eq(date_util.resolve({ year = 2026, month = 2, day = 22 }, themes), "birthday", "birthday")
eq(date_util.resolve({ year = 2026, month = 2, day = 14 }, themes), "valentines_day", "valentines")
eq(date_util.resolve({ year = 2026, month = 10, day = 31 }, themes), "halloween", "halloween")
eq(date_util.resolve({ year = 2026, month = 11, day = 15 }, themes), "starwars", "starwars")
eq(date_util.resolve({ year = 2026, month = 12, day = 30 }, themes), "xmas", "xmas before new year")
eq(date_util.resolve({ year = 2026, month = 1, day = 5 }, themes), "xmas", "xmas after new year")
eq(date_util.resolve({ year = 2026, month = 7, day = 1 }, themes), "anime", "anime fallback")
eq(vim.inspect(themes), snapshot, "resolve must not mutate themes")

headers.setup {
	rng = function()
		return 1
	end,
}

eq(headers.get_theme { year = 2026, month = 12, day = 30 }, "xmas", "get_theme")

local expected_xmas = table.concat(vim.fn.readfile "headers/xmas/1.txt", "\n")
eq(headers.get_header { year = 2026, month = 12, day = 30 }, expected_xmas, "xmas header")

headers.setup {
	themes = {
		{ theme = "anime", from = { month = 1, day = 1 }, to = { month = 12, day = 31 }, include = { "6" } },
	},
	rng = function()
		return 1
	end,
}

local expected_anime = table.concat(vim.fn.readfile "headers/anime/6.txt", "\n")
eq(headers.get_header { year = 2026, month = 7, day = 1 }, expected_anime, "include filter")

headers.setup {
	themes = { { theme = "missing", month = 1, day = 1 } },
	rng = function()
		return 1
	end,
}

local expected_default = table.concat(vim.fn.readfile "headers/default/LazyVim.txt", "\n")
eq(headers.get_header { year = 2026, month = 1, day = 1 }, expected_default, "fallback header")

print "all tests passed"
