local util = require("colorbuddy.util")
local RGB = require("colorbuddy.data.rgb")

local setmetatable = setmetatable
local string_byte = string.byte
local parse_hex_values = RGB._parse_hex_values
local hsl_to_rgb_values = RGB._hsl_to_rgb_values
local rgb_values_to_vim = RGB._rgb_values_to_vim

---@class ColorbuddyHSL
---@field H number: Hue, 0-359 (cannot be 360, wraps around)
---@field S number: Saturation, 0.0 - 1.0, (0 is gray, 1 is full saturation)
---@field L number: Lightness, 0.0 - 1.0 (0 is black, 1 is white)
local HSL = {}

HSL.__index = HSL
HSL.__tostring = function(self)
  return string.format("hsl(%s, %s, %s)", self.H, util.fmt_percent(self.S), util.fmt_percent(self.L))
end

function HSL:new(h, s, l)
  assert(util.between(h, 0, 360), "h must be between 0 and 360")
  assert(util.between(s, 0, 1), "s must be between 0 and 1")
  assert(util.between(l, 0, 1), "l must be between 0 and 1")

  if h == 360 then
    h = 0
  end

  return setmetatable({
    H = h,
    S = s,
    L = l,
  }, self)
end

function HSL.is_hsl(val)
  return val and type(val) == "table" and getmetatable(val) == HSL
end

function HSL:_from_rgb_values(r, g, b)
  local min = r < g and r or g
  if b < min then
    min = b
  end
  if min < 0 then
    min = 0
  end

  local max = r > g and r or g
  if b > max then
    max = b
  end
  if max > 1 then
    max = 1
  end

  local delta = max - min
  local sum = min + max
  local l = sum * 0.5

  -- Achromatic, can skip the rest
  if max == min then
    local h_ach = max * 360
    if h_ach == 360 then
      h_ach = 0
    end
    return setmetatable({
      H = h_ach,
      S = 0,
      L = l,
    }, HSL)
  end

  local s
  if l < 0.5 then
    s = delta / sum
  else
    s = delta / (2 - max - min)
  end

  local h = 0
  if delta > 0 then
    -- if max == r and max ~= g then h = h + (g-b)/delta end

    if max == r then
      h = (g - b) / delta
      if g < b then
        h = h + 6
      end
    elseif max == g then
      h = 2 + (b - r) / delta
    elseif max == b then
      h = 4 + (r - g) / delta
    end
    h = h / 6
  end

  if h < 0 then
    h = h + 1
  end
  if h > 1 then
    h = h - 1
  end

  if h >= 0 and h <= 1 and s >= 0 and s <= 1 and l >= 0 and l <= 1 then
    local h_deg = h * 360
    if h_deg == 360 then
      h_deg = 0
    end
    return setmetatable({
      H = h_deg,
      S = s,
      L = l,
    }, self)
  end

  -- return math.floor(h * 360), s, l
  assert(util.between(h, 0, 1), "h must not be negative by now")
  assert(util.between(s, 0, 1), "s must be between 0 and 1")
  assert(util.between(l, 0, 1), "l must be between 0 and 1")
  return self:new(h * 360, s, l)
end

--- Create a new HSL from an RGB type
---@param rgb ColorbuddyRGB: RGB value (already validated)
---@return ColorbuddyHSL
function HSL:from_rgb(rgb)
  return self:_from_rgb_values(rgb.r, rgb.g, rgb.b)
end

--- Return an HSL from a #RRGGBB string
---@param str string
---@return ColorbuddyHSL
function HSL:from_vim(str)
  assert(string_byte(str, 1) == 35, "string color: improperly formatted #RRGGBB")
  assert(#str == 7, "string color: improper length, must be 7")
  local r, g, b = parse_hex_values(str)
  return HSL:_from_rgb_values(r, g, b)
end

--- Convert HSL to #RRGGBB string
---@return string
function HSL:to_vim()
  local h = assert(self.H, "Must have H")
  local s = assert(self.S, "Must have S")
  local l = assert(self.L, "Must have L")
  local r, g, b = hsl_to_rgb_values(h, s, l)
  return rgb_values_to_vim(r, g, b)
end

return HSL
