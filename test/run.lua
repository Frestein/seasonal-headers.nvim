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

eq(date_util.calculate_easter(2025).month, 4, "easter 2025 month")
eq(date_util.calculate_easter(2025).day, 20, "easter 2025 day")
eq(date_util.calculate_us_thanksgiving(2025).day, 27, "thanksgiving 2025 day")
eq(date_util.resolve({ year = 2026, month = 1, day = 1 }, nil), nil, "nil themes")

local leap = { { theme = "leap", month = 2, day = 29 } }
eq(date_util.resolve({ year = 2024, month = 2, day = 29 }, leap), "leap", "leap day")

local partial = { { theme = "partial", from = { month = 6, day = 1 } } }
eq(date_util.resolve({ year = 2026, month = 6, day = 1 }, partial), "partial", "from only start")
eq(date_util.resolve({ year = 2026, month = 6, day = 2 }, partial), nil, "from only end")

local holiday_range = { { theme = "easter_week", holiday = "easter", to = { month = 4, day = 12 } } }
eq(date_util.resolve({ year = 2026, month = 4, day = 10 }, holiday_range), "easter_week", "holiday range")
eq(date_util.resolve({ year = 2025, month = 4, day = 20 }, holiday_range), "easter_week", "late easter start")
eq(date_util.resolve({ year = 2026, month = 1, day = 10 }, holiday_range), "easter_week", "late easter wrap")
eq(date_util.resolve({ year = 2026, month = 4, day = 13 }, holiday_range), nil, "late easter end")

local easter_tail = { { theme = "easter_tail", holiday = "easter", to = { month = 3, day = 31 } } }
eq(date_util.resolve({ year = 2024, month = 1, day = 1 }, easter_tail), "easter_tail", "holiday wraps back")
eq(date_util.resolve({ year = 2025, month = 1, day = 1 }, easter_tail), nil, "holiday does not leak")

local same_month = { { theme = "same_month", from = { month = 12, day = 26 }, to = { month = 12, day = 25 } } }
eq(date_util.resolve({ year = 2026, month = 12, day = 26 }, same_month), "same_month", "same month wrap start")
eq(date_util.resolve({ year = 2027, month = 1, day = 1 }, same_month), "same_month", "same month wrap inside")

local leap_window = { { theme = "leap_window", from = { month = 2, day = 29 }, to = { month = 3, day = 1 } } }
eq(date_util.resolve({ year = 2025, month = 2, day = 28 }, leap_window), "leap_window", "leap clamp start")
eq(date_util.resolve({ year = 2025, month = 3, day = 1 }, leap_window), "leap_window", "leap clamp end")
eq(date_util.resolve({ year = 2025, month = 3, day = 2 }, leap_window), nil, "leap clamp outside")
eq(date_util.resolve({ year = 2024, month = 2, day = 28 }, leap_window), nil, "leap day in leap year")

eq(pcall(date_util.resolve, { month = 1, day = 1 }, {}), false, "date needs a year")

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

headers.setup {
	themes = vim.deepcopy(headers.defaults.themes),
	user_headers_dir = false,
	rng = function()
		return 1
	end,
}

for _, rule in ipairs(headers.defaults.themes) do
	local list = headers._headers[rule.theme]
	if not list or #list == 0 then
		error(("default theme %q has no headers"):format(rule.theme), 0)
	end
end

local expected_thanksgiving = table.concat(vim.fn.readfile "headers/us_thanksgiving/1.txt", "\n")
eq(headers.get_header { year = 2026, month = 11, day = 26 }, expected_thanksgiving, "thanksgiving header")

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

headers.setup {
	themes = {
		{ theme = "xmas", month = 12, day = 24, include = { "1" } },
		{ theme = "xmas", month = 12, day = 25, include = { "2" } },
	},
	user_headers_dir = false,
	rng = function()
		return 1
	end,
}
eq(headers.get_header { year = 2026, month = 12, day = 24 }, expected_xmas, "per rule include first")
eq(headers.get_header { year = 2026, month = 12, day = 25 }, expected_second_xmas, "per rule include second")

headers.setup {
	themes = { { theme = "xmas", month = 12, day = 24, include = { "2" }, exclude = { "2" } } },
	user_headers_dir = false,
	rng = function()
		return 1
	end,
}
eq(headers.get_header { year = 2026, month = 12, day = 24 }, expected_second_xmas, "include beats exclude")

headers.setup {
	themes = { { theme = "xmas", month = 12, day = 24, include = { "missing" } } },
	user_headers_dir = false,
	rng = function()
		return 1
	end,
}
eq(headers.get_theme { year = 2026, month = 12, day = 24 }, "xmas", "theme before filtering")
eq(headers.get_header { year = 2026, month = 12, day = 24 }, expected_default, "empty filter falls back")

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

local function header_with_rng(rng)
	headers.setup {
		themes = { { theme = "xmas", month = 12, day = 24 } },
		user_headers_dir = false,
		rng = rng,
	}

	return headers.get_header { year = 2026, month = 12, day = 24 }
end

eq(
	header_with_rng(function()
		return nil
	end),
	expected_xmas,
	"nil rng"
)
eq(
	header_with_rng(function()
		return 0
	end),
	expected_xmas,
	"zero rng"
)
eq(
	header_with_rng(function()
		return -5
	end),
	expected_xmas,
	"negative rng"
)
eq(
	header_with_rng(function()
		return "2"
	end),
	expected_second_xmas,
	"string rng"
)
eq(
	header_with_rng(function()
		return 999
	end),
	expected_second_xmas,
	"large rng"
)
eq(
	header_with_rng(function()
		return 1.9
	end),
	expected_xmas,
	"fractional rng"
)
eq(
	header_with_rng(function()
		return 0 / 0
	end),
	expected_xmas,
	"nan rng"
)

math.randomseed(7)
local expected_random = math.random()
math.randomseed(7)
headers.setup {
	themes = { { theme = "xmas", month = 12, day = 24 } },
	user_headers_dir = false,
}
eq(math.random(), expected_random, "setup keeps math.random state")
local default_header = headers.get_header { year = 2026, month = 12, day = 24 }
eq(type(default_header), "string", "default rng returns a header")
eq(default_header == expected_xmas or default_header == expected_second_xmas, true, "default rng picks bundled art")

headers.setup {
	themes = { { theme = "xmas", month = 12, day = 24 } },
	user_headers_dir = vim.fn.tempname() .. "/missing",
	rng = function()
		return 1
	end,
}
eq(headers.get_header { year = 2026, month = 12, day = 24 }, expected_xmas, "missing user dir")

dir = make_user_dir()
vim.fn.mkdir(vim.fs.joinpath(dir, "xmas", "bad.txt"), "p")
put_header(dir, "xmas", "1", "readable xmas")
headers.setup {
	themes = { { theme = "xmas", month = 12, day = 24 } },
	user_headers_dir = dir,
	rng = function()
		return 1
	end,
}
eq(headers.get_header { year = 2026, month = 12, day = 24 }, "readable xmas", "skips directories")
eq(#headers._headers.xmas, 2, "skips directories without dropping files")
vim.fn.delete(dir, "rf")

dir = make_user_dir()
vim.fn.mkdir(vim.fs.joinpath(dir, "xmas"), "p")
vim.uv.fs_symlink(vim.fs.joinpath(dir, "missing.txt"), vim.fs.joinpath(dir, "xmas", "broken.txt"))
put_header(dir, "xmas", "2", "second xmas")
headers.setup {
	themes = { { theme = "xmas", month = 12, day = 24 } },
	user_headers_dir = dir,
	rng = function()
		return 1
	end,
}
eq(headers.get_header { year = 2026, month = 12, day = 24 }, "second xmas", "skips broken links")
vim.fn.delete(dir, "rf")

local base = vim.fn.tempname()
dir = base .. "[1]"
put_header(dir, "xmas", "1", "literal path")
headers.setup {
	themes = { { theme = "xmas", month = 12, day = 24 } },
	user_headers_dir = dir,
	rng = function()
		return 1
	end,
}
eq(headers.get_header { year = 2026, month = 12, day = 24 }, "literal path", "glob metacharacters")
vim.fn.delete(base, "rf")

local cwd = vim.fn.getcwd()
dir = make_user_dir()
vim.fn.chdir(dir)
headers.setup {
	themes = { { theme = "xmas", month = 12, day = 24 } },
	user_headers_dir = false,
	rng = function()
		return 1
	end,
}
eq(headers.get_header { year = 2026, month = 12, day = 24 }, expected_xmas, "cwd independent")
vim.fn.chdir(cwd)
vim.fn.delete(dir, "rf")

headers.setup {
	themes = { { theme = "xmas", month = 12, day = 24 } },
	user_headers_dir = false,
	rng = function()
		return 1
	end,
}
local ok, err = pcall(headers.setup, { user_headers_dir = 42 })
eq(ok, false, "broken options must fail")
eq(type(err), "string", "broken options report an error")
eq(headers.options.user_headers_dir, false, "options survive a failed setup")
eq(headers.get_header { year = 2026, month = 12, day = 24 }, expected_xmas, "headers survive a failed setup")

local function expect_error(opts, pattern, message)
	local ok, err = pcall(headers.setup, opts)
	eq(ok, false, message)
	eq(type(err), "string", message)
	eq(err:find(pattern, 1, true) ~= nil, true, message .. ": " .. tostring(err))
end

expect_error({ themes = { { month = 1, day = 1 } } }, "themes[1].theme", "rule without theme")
expect_error({ themes = { { theme = "x", month = 1 } } }, "month and day", "rule without day")
expect_error({ themes = { { theme = "x", to = { month = 1, day = 1 } } } }, "from is required", "to without from")
expect_error({ themes = { { theme = "x", holiday = "yule" } } }, "holiday", "unknown holiday")
expect_error({ themes = { { theme = "x", month = 2, day = 30 } } }, "day", "impossible day")
expect_error({ themes = { { theme = "x", month = 1, day = 1, include = { 1 } } } }, "include", "bad include")
expect_error({ rng = true }, "rng", "rng must be a function")
expect_error({ user_headers_dir = 42 }, "user_headers_dir", "user dir must be a string")
expect_error({ default_theme = 1 }, "default_theme", "default theme must be a string")

headers.setup {
	default_theme = "empty",
	themes = {},
	user_headers_dir = false,
	rng = function()
		return 1
	end,
}
eq(headers.get_header { year = 2026, month = 12, day = 24 }, nil, "no headers")

local saved_user_dir = headers.defaults.user_headers_dir
headers.defaults.user_headers_dir = false
headers.options = nil
headers._headers = nil
eq(headers.get_theme { year = 2026, month = 2, day = 14 }, "valentines_day", "lazy setup")
headers.defaults.user_headers_dir = saved_user_dir

print "all tests passed"
