{#- base46's theme table for NvChad, built from the terminal palette as the Terminal board draws
    it: keywords ANSI 1 (red), types 6 (cyan), strings 2 (green), numbers 3 (yellow), comments 8
    (bright black, italic), functions 4 (blue), punctuation 7. lighten() is base46's own, run when
    nvim compiles the theme. -#}
local M = {}

local lighten = require("base46.colors").change_hex_lightness

local term_bg = "{{ term.bg.hex }}"
local term_fg = "{{ term.fg.hex }}"

M.base_30 = {
  white = term_fg,
  black = term_bg,
  darker_black = lighten(term_bg, -2),
  black2 = "{{ extra['void-1'].hex }}",
  one_bg = "{{ extra['void-2'].hex }}",
  one_bg2 = "{{ extra['void-3'].hex }}",
  one_bg3 = "{{ extra['line-2'].hex }}",
  grey = "{{ ansi[8].hex }}",
  grey_fg = lighten("{{ ansi[8].hex }}", 6),
  grey_fg2 = lighten("{{ ansi[8].hex }}", 12),
  light_grey = "{{ extra['ink-3'].hex }}",
  red = "{{ ansi[1].hex }}",
  baby_pink = "{{ ansi[9].hex }}",
  pink = "{{ ansi[5].hex }}",
  line = "{{ extra['line-2'].hex }}",
  green = "{{ ansi[2].hex }}",
  vibrant_green = "{{ ansi[10].hex }}",
  blue = "{{ ansi[4].hex }}",
  nord_blue = "{{ ansi[12].hex }}",
  yellow = "{{ ansi[3].hex }}",
  sun = "{{ ansi[11].hex }}",
  purple = "{{ ansi[5].hex }}",
  dark_purple = "{{ ansi[13].hex }}",
  teal = "{{ ansi[14].hex }}",
  orange = "{{ ansi[9].hex }}",
  cyan = "{{ ansi[6].hex }}",
  statusline_bg = "{{ extra['void-1'].hex }}",
  pmenu_bg = "{{ ansi[1].hex }}",
  folder_bg = "{{ ansi[6].hex }}",
  lightbg = "{{ extra['void-3'].hex }}",
}

M.base_16 = {
  base00 = term_bg,
  base01 = "{{ extra['void-1'].hex }}",
  base02 = "{{ term.selection_bg.hex }}",
  base03 = "{{ ansi[8].hex }}",
  base04 = "{{ ansi[7].hex }}",
  base05 = term_fg,
  base06 = "{{ ansi[15].hex }}",
  base07 = "{{ ansi[15].hex }}",
  base08 = "{{ ansi[7].hex }}",
  base09 = "{{ ansi[3].hex }}",
  base0A = "{{ ansi[6].hex }}",
  base0B = "{{ ansi[2].hex }}",
  base0C = "{{ ansi[6].hex }}",
  base0D = "{{ ansi[4].hex }}",
  base0E = "{{ ansi[1].hex }}",
  base0F = "{{ ansi[9].hex }}",
}

M.type = "{{ mode }}"

M.polish_hl = {
  defaults = {
    Comment = { italic = true, fg = "{{ ansi[8].hex }}" },
    CursorLine = { bg = "{{ extra['void-2'].hex }}" },
    CursorLineNr = { fg = "{{ extra['red-hi'].hex }}" },
    LineNr = { fg = "{{ ansi[8].hex }}" },
    Visual = { bg = "{{ term.selection_bg.hex }}" },
  },
  syntax = {
    Keyword = { fg = "{{ ansi[1].hex }}" },
    Type = { fg = "{{ ansi[6].hex }}" },
    String = { fg = "{{ ansi[2].hex }}" },
    Number = { fg = "{{ ansi[3].hex }}" },
    Boolean = { fg = "{{ ansi[3].hex }}" },
    Function = { fg = "{{ ansi[4].hex }}" },
    Delimiter = { fg = "{{ ansi[7].hex }}" },
  },
  treesitter = {
    ["@comment"] = { italic = true, fg = "{{ ansi[8].hex }}" },
    ["@keyword"] = { fg = "{{ ansi[1].hex }}" },
    ["@type"] = { fg = "{{ ansi[6].hex }}" },
    ["@type.builtin"] = { fg = "{{ ansi[6].hex }}" },
    ["@string"] = { fg = "{{ ansi[2].hex }}" },
    ["@number"] = { fg = "{{ ansi[3].hex }}" },
    ["@boolean"] = { fg = "{{ ansi[3].hex }}" },
    ["@function"] = { fg = "{{ ansi[4].hex }}" },
    ["@function.call"] = { fg = "{{ ansi[4].hex }}" },
    ["@punctuation.delimiter"] = { fg = "{{ ansi[7].hex }}" },
    ["@punctuation.bracket"] = { fg = "{{ ansi[7].hex }}" },
  },
}

return M
