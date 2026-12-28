local util = require("colorbuddy.util")

local math_floor = math.floor
local string_byte = string.byte
local string_format = string.format
local setmetatable = setmetatable

local HEX_NIBBLE = util._hex_nibble
local BYTE_TO_NORM = util._byte_to_norm
local HEX_BYTE = util._hex_byte
local hue_to_rgb = util._hue_to_rgb

local ONE_THIRD = 1 / 3

local function clamp01(val)
  if val < 0 then
    return 0
  end
  if val > 1 then
    return 1
  end
  return val
end

local function parse_hex_values(str)
  local b1, b2, b3, b4, b5, b6 = string_byte(str, 2, 7)
  local r1, r2 = HEX_NIBBLE[b1], HEX_NIBBLE[b2]
  local g1, g2 = HEX_NIBBLE[b3], HEX_NIBBLE[b4]
  local bl1, bl2 = HEX_NIBBLE[b5], HEX_NIBBLE[b6]
  assert(r1 and r2 and g1 and g2 and bl1 and bl2, "string color: improperly formatted #RRGGBB")

  return BYTE_TO_NORM[r1 * 16 + r2], BYTE_TO_NORM[g1 * 16 + g2], BYTE_TO_NORM[bl1 * 16 + bl2]
end

local function hsl_to_rgb_values(h, s, l)
  -- h = (h % 360) / 360
  h = (h / 360) % 1

  if s == 0 then
    -- Achromatic result
    return l, l, l
  end

  local m2
  if l <= 0.5 then
    m2 = l * (s + 1)
  else
    m2 = (l + s) - (l * s)
  end

  local m1 = l * 2 - m2
  local diff = m2 - m1

  return clamp01(hue_to_rgb(m1, m2, diff, h + ONE_THIRD)),
    clamp01(hue_to_rgb(m1, m2, diff, h)),
    clamp01(hue_to_rgb(m1, m2, diff, h - ONE_THIRD))
end

local function rgb_values_to_vim(r, g, b)
  local ri = math_floor(r * 255 + 0.5)
  local gi = math_floor(g * 255 + 0.5)
  local bi = math_floor(b * 255 + 0.5)
  local rh, gh, bh = HEX_BYTE[ri], HEX_BYTE[gi], HEX_BYTE[bi]
  if rh and gh and bh then
    return "#" .. rh .. gh .. bh
  end
  return string_format("#%02x%02x%02x", ri, gi, bi)
end

---@class ColorbuddyRGB
---@field r number: red value: 0.0 - 1.0
---@field g number: green value: 0.0 - 1.0
---@field b number: blue value: 0.0 - 1.0
local RGB = {}
RGB.__index = RGB

RGB._parse_hex_values = parse_hex_values
RGB._hsl_to_rgb_values = hsl_to_rgb_values
RGB._rgb_values_to_vim = rgb_values_to_vim

--- Create an RGB from rgb values
---@param r number: 0.0 - 1.0
---@param g number: 0.0 - 1.0
---@param b number: 0.0 - 1.0
---@return ColorbuddyRGB
function RGB:new(r, g, b)
  assert(util.between(r, 0, 1), "r must be between 0 and 1")
  assert(util.between(g, 0, 1), "g must be between 0 and 1")
  assert(util.between(b, 0, 1), "b must be between 0 and 1")

  return setmetatable({
    r = r,
    g = g,
    b = b,
  }, self)
end

function RGB:from_string(str)
  assert(str:sub(1, 1) == "#", "string color: improperly formatted #RRGGBB")
  assert(str:len() == 7, "string color: improper length, must be 7")

  local r, g, b = parse_hex_values(str)
  return setmetatable({
    r = r,
    g = g,
    b = b,
  }, RGB)
end

function RGB.is_rgb(val)
  return val and type(val) == "table" and getmetatable(val) == RGB
end

--- Create a new RGB type from an HSL type
---@param hsl ColorbuddyHSL
function RGB:from_hsl(hsl)
  local h = assert(hsl.H, "Must have H")
  local s = assert(hsl.S, "Must have S")
  local l = assert(hsl.L, "Must have L")

  local r, g, b = hsl_to_rgb_values(h, s, l)
  if r >= 0 and r <= 1 and g >= 0 and g <= 1 and b >= 0 and b <= 1 then
    return setmetatable({
      r = r,
      g = g,
      b = b,
    }, RGB)
  end

  return RGB:new(r, g, b)
end

--- Take an RGB value and convert a vim value of #RRGGBB
function RGB:to_vim()
  -- TODO(limits)
  return rgb_values_to_vim(self.r, self.g, self.b)
end

return RGB
