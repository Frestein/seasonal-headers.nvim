# seasonal-headers.nvim

Seasonal ASCII headers for Neovim dashboards.

`seasonal-headers.nvim` picks a header from a date-based theme and returns it as a string. It does not draw a dashboard or own any keymaps: feed the string into `snacks.nvim`, `alpha-nvim`, `dashboard.nvim`, or any other greeter.

## Features

- Date-based theme selection: birthdays, holidays, months, and custom ranges.
- Plain-text headers in `headers/<theme>/*.txt`, so adding art means adding a file.
- `include` and `exclude` filters for picking a subset of a theme.
- Automatic fallback to the `default` theme.
- No dependencies.

## Installation

With `lazy.nvim`:

```lua
{
  "Frestein/seasonal-headers.nvim",
  url = "https://codeberg.org/Frestein/seasonal-headers.nvim.git",
  version = "v0.1.0",
  opts = {},
}
```

The repo is also usable with any plugin manager that can clone from Codeberg.

## Usage

```lua
local headers = require "seasonal-headers"

-- Explicit setup is optional; get_header() calls it on first use.
headers.setup {
  default_theme = "default",
  themes = {
    { theme = "birthday", month = 2, day = 22 },
    { theme = "xmas", from = { month = 12, day = 28 }, to = { month = 1, day = 14 } },
    {
      theme = "anime",
      from = { month = 1, day = 1 },
      to = { month = 12, day = 31 },
      include = { "6", "11", "13", "15", "16" },
    },
  },
}

local header = headers.get_header()
```

Both `get_header()` and `get_theme()` accept an optional date table, which is useful for tests:

```lua
headers.get_theme { year = 2026, month = 12, day = 30 } -- "xmas"
headers.get_header { year = 2026, month = 2, day = 22 } -- a birthday header
```

### Snacks dashboard

```lua
{
  "folke/snacks.nvim",
  opts = {
    dashboard = {
      preset = {
        header = require("seasonal-headers").get_header(),
      },
    },
  },
}
```

### Other dashboards

The module returns a plain string, so any `header`/`logo` option taking a string works.

## Configuration

| Option          | Default     | Description                                      |
| --------------- | ----------- | ------------------------------------------------ |
| `default_theme` | `"default"` | Theme used when no configured theme matches      |
| `themes`        | see below   | Ordered theme rules; the first match wins        |
| `headers_dir`   | plugin root | Directory containing `headers/<theme>/*.txt`     |
| `rng`           | `math.random` | Function called with the header count          |

A theme rule can use:

- `month` and `day` for a single date;
- `from` and `to` for an inclusive date range that may cross a year boundary;
- `holiday = "easter"` or `holiday = "us_thanksgiving"` for movable holidays;
- `include` to load only named files, e.g. `{ "6", "11" }`;
- `exclude` to skip named files when `include` is empty.

Theme files are named `<name>.txt`, where `<name>` is the value used in `include`/`exclude`.

## Default themes

- `birthday` — February 22
- `valentines_day` — February 14
- `halloween` — October 31
- `starwars` — November 1–30
- `xmas` — December 28–January 14
- `anime` — all year, with a curated subset of files

The `headers/` directory also contains art for other themes. Add matching rules in `opts.themes` to use them.

## Development

```sh
nvim -l test/run.lua
stylua --check .
```

`nvim -l` skips the user config, so the tests do not depend on your Neovim setup.

## Acknowledgments

The date-range resolution and movable-holiday calculations were adapted from [folke/drop.nvim](https://github.com/folke/drop.nvim), specifically commit `f27c147af59c41712dd3d513cb03f4fae7aec46d`. That project is licensed under the Apache License, Version 2.0; see [LICENSE](LICENSE).

Header artwork is collected separately and is not derived from `drop.nvim`.

## License

Apache License 2.0. See [LICENSE](LICENSE).
