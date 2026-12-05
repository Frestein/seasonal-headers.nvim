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

local defaults = vim.deepcopy(headers.defaults.themes)
local snapshot = vim.inspect(defaults)

eq(date_util.resolve({ year = 2026, month = 2, day = 14 }, defaults), "valentines_day", "valentines")
eq(date_util.resolve({ year = 2026, month = 3, day = 17 }, defaults), "st_patricks_day", "st_patricks")
eq(date_util.resolve({ year = 2026, month = 4, day = 5 }, defaults), "easter", "easter")
eq(date_util.resolve({ year = 2026, month = 5, day = 4 }, defaults), "starwars", "starwars")
eq(date_util.resolve({ year = 2026, month = 7, day = 4 }, defaults), "us_independence_day", "independence")
eq(date_util.resolve({ year = 2026, month = 7, day = 15 }, defaults), "beach", "beach")
eq(date_util.resolve({ year = 2026, month = 10, day = 31 }, defaults), "halloween", "halloween")
eq(date_util.resolve({ year = 2026, month = 11, day = 26 }, defaults), "us_thanksgiving", "thanksgiving")
eq(date_util.resolve({ year = 2026, month = 12, day = 24 }, defaults), "xmas", "xmas")
eq(date_util.resolve({ year = 2026, month = 12, day = 30 }, defaults), "snow", "snow before new year")
eq(date_util.resolve({ year = 2026, month = 1, day = 5 }, defaults), "snow", "snow after new year")
eq(date_util.resolve({ year = 2026, month = 3, day = 25 }, defaults), "garden", "garden")
eq(date_util.resolve({ year = 2026, month = 9, day = 1 }, defaults), nil, "no default theme")
eq(vim.inspect(defaults), snapshot, "resolve must not mutate themes")

local user_themes = {
	{ theme = "birthday", month = 2, day = 22 },
	{ theme = "valentines_day", month = 2, day = 14 },
	{ theme = "halloween", month = 10, day = 31 },
	{ theme = "starwars", from = { month = 11, day = 1 }, to = { month = 11, day = 30 } },
	{ theme = "xmas", from = { month = 12, day = 28 }, to = { month = 1, day = 14 } },
	{
		theme = "anime",
		from = { month = 1, day = 1 },
		to = { month = 12, day = 31 },
		include = { "6", "11", "13", "15", "16" },
	},
}

headers.setup {
	themes = user_themes,
	user_headers_dir = false,
	rng = function()
		return 1
	end,
}

eq(headers.get_theme { year = 2026, month = 2, day = 22 }, "birthday", "user birthday")
eq(headers.get_theme { year = 2026, month = 11, day = 15 }, "starwars", "user starwars")
eq(headers.get_theme { year = 2026, month = 12, day = 30 }, "xmas", "user xmas")
eq(headers.get_theme { year = 2026, month = 1, day = 5 }, "xmas", "user xmas wrap")
eq(headers.get_theme { year = 2026, month = 7, day = 1 }, "anime", "user anime")

local expected_xmas = table.concat(vim.fn.readfile "headers/xmas/1.txt", "\n")
eq(headers.get_header { year = 2026, month = 12, day = 30 }, expected_xmas, "xmas header")

headers.setup {
	themes = {
		{ theme = "anime", from = { month = 1, day = 1 }, to = { month = 12, day = 31 }, include = { "6" } },
	},
	user_headers_dir = false,
	rng = function()
		return 1
	end,
}

local expected_anime = table.concat(vim.fn.readfile "headers/anime/6.txt", "\n")
eq(headers.get_header { year = 2026, month = 7, day = 1 }, expected_anime, "include filter")

headers.setup {
	themes = { { theme = "missing", month = 1, day = 1 } },
	user_headers_dir = false,
	rng = function()
		return 1
	end,
}

local expected_default = table.concat(vim.fn.readfile "headers/default/LazyVim.txt", "\n")
eq(headers.get_header { year = 2026, month = 1, day = 1 }, expected_default, "fallback header")

local function make_user_dir()
	local dir = vim.fn.tempname()
	vim.fn.mkdir(dir, "p")
	return dir
end

local function put_header(dir, theme, name, content)
	local path = vim.fs.joinpath(dir, theme, name .. ".txt")
	vim.fn.mkdir(vim.fs.dirname(path), "p")
	vim.fn.writefile({ content }, path)
end

local dir = make_user_dir()
put_header(dir, "birthday", "4", "my birthday")
headers.setup {
	themes = { { theme = "birthday", month = 2, day = 22 } },
	user_headers_dir = dir,
	rng = function()
		return 1
	end,
}
eq(headers.get_header { year = 2026, month = 2, day = 22 }, "my birthday", "user override")
vim.fn.delete(dir, "rf")

dir = make_user_dir()
put_header(dir, "custom", "1", "custom art")
headers.setup {
	themes = { { theme = "custom", month = 3, day = 3 } },
	user_headers_dir = dir,
	rng = function()
		return 1
	end,
}
eq(headers.get_header { year = 2026, month = 3, day = 3 }, "custom art", "user theme")
vim.fn.delete(dir, "rf")

dir = make_user_dir()
put_header(dir, "anime", "6", "user anime")
headers.setup {
	themes = {
		{ theme = "anime", from = { month = 1, day = 1 }, to = { month = 12, day = 31 }, include = { "6" } },
	},
	user_headers_dir = dir,
	rng = function()
		return 1
	end,
}
eq(headers.get_header { year = 2026, month = 7, day = 1 }, "user anime", "user include")
vim.fn.delete(dir, "rf")

dir = make_user_dir()
put_header(dir, "xmas", "1", "user xmas")
headers.setup {
	themes = { { theme = "xmas", month = 12, day = 24, exclude = { "1" } } },
	user_headers_dir = dir,
	rng = function()
		return 1
	end,
}
local expected_second_xmas = table.concat(vim.fn.readfile "headers/xmas/2.txt", "\n")
eq(headers.get_header { year = 2026, month = 12, day = 24 }, expected_second_xmas, "user exclude")
vim.fn.delete(dir, "rf")

dir = make_user_dir()
put_header(dir, "xmas", "1", "user xmas")
headers.setup {
	themes = { { theme = "xmas", month = 12, day = 24 } },
	user_headers_dir = false,
	rng = function()
		return 1
	end,
}
eq(headers.get_header { year = 2026, month = 12, day = 24 }, expected_xmas, "disabled overlay")
vim.fn.delete(dir, "rf")

print "all tests passed"
