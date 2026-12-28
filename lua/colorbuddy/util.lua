-- TODO: Use newer `vim.tbl_` methods when I get a chance.

-- Pretty much all of the util functions come from:
--      https://github.com/yuri/lua-colors/blob/master/lua/colors.lua
local math_floor = math.floor
local string_byte = string.byte
local string_format = string.format

local ONE_SIXTH = 1 / 6
local ONE_THIRD = 1 / 3
local TWO_THIRDS = 2 / 3

-- Precomputed lookup tables for #RRGGBB hex parsing and formatting:
-- - HEX_NIBBLE[byte]: ASCII '0'..'9' -> 0..9, 'A'..'F' / 'a'..'f' -> 10..15, nil otherwise.
-- - BYTE_TO_NORM[i]: exact IEEE-754 binary64 `i / 255` for i in 0..255 (0 ULP vs `tonumber(...) / 255`).
-- - HEX_BYTE[i]: lowercase two-character hex string `"00"`..`"ff"` for i in 0..255.
local HEX_NIBBLE = {}
for i = 0, 9 do
  HEX_NIBBLE[48 + i] = i
end
for i = 0, 5 do
  HEX_NIBBLE[65 + i] = 10 + i
  HEX_NIBBLE[97 + i] = 10 + i
end

local BYTE_TO_NORM = {}
local HEX_BYTE = {}
for i = 0, 255 do
  BYTE_TO_NORM[i] = i / 255
  HEX_BYTE[i] = string_format("%02x", i)
end

local util = {}

util._hex_nibble = HEX_NIBBLE
util._byte_to_norm = BYTE_TO_NORM
util._hex_byte = HEX_BYTE

local function clamp01(val)
  if val < 0 then
    return 0
  end
  if val > 1 then
    return 1
  end
  return val
end

local function hue_to_rgb(p, q, diff, hue)
  if hue < 0 then
    hue = hue + 1
  end
  if hue > 1 then
    hue = hue - 1
  end

  if hue < ONE_SIXTH then
    return p + diff * hue * 6
  end
  if hue < 0.5 then
    return q
  end
  if hue < TWO_THIRDS then
    return p + diff * (TWO_THIRDS - hue) * 6
  end
  return p
end

util._hue_to_rgb = hue_to_rgb

util.tbl_slice = function(tbl, first, last, step)
  local sliced = {}

  for i = first or 1, last or #tbl, step or 1 do
    sliced[#sliced + 1] = tbl[i]
  end

  return sliced
end

util.tbl_extend = function(t1, t2)
  local t3 = {}
  for i = 1, #t1 do
    t3[i] = t1[i]
  end

  for i = 1, #t2 do
    t3[#t1 + i] = t2[i]
  end

  return t3
end

util.rgb_string_to_hsl = function(rgb)
  local b1, b2, b3, b4, b5, b6 = string_byte(rgb, 2, 7)
  local r1, r2 = HEX_NIBBLE[b1], HEX_NIBBLE[b2]
  local g1, g2 = HEX_NIBBLE[b3], HEX_NIBBLE[b4]
  local bl1, bl2 = HEX_NIBBLE[b5], HEX_NIBBLE[b6]
  if r1 and r2 and g1 and g2 and bl1 and bl2 then
    return util.rgb_to_hsl(
      BYTE_TO_NORM[r1 * 16 + r2],
      BYTE_TO_NORM[g1 * 16 + g2],
      BYTE_TO_NORM[bl1 * 16 + bl2]
    )
  end
  return util.rgb_to_hsl(
    tonumber(rgb:sub(2, 3), 16) / 255,
    tonumber(rgb:sub(4, 5), 16) / 255,
    tonumber(rgb:sub(6, 7), 16) / 255
  )
end

--- Converts an RGB triplet to HSL.
-- (see http://easyrgb.com)
--
-- @param r              red (0.0-1.0)
-- @param g              green (0.0-1.0)
-- @param b              blue (0.0-1.0)
-- @return               corresponding H, S and L components
util.rgb_to_hsl = function(r, g, b)
  r = r or 0
  g = g or 0
  b = b or 0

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
  local h, s, l = 0, 0, sum * 0.5

  -- Achromatic, can skip the rest
  if max == min then
    return max * 359, 0, l
  end

  if l < 0.5 then
    s = delta / sum
  else
    s = delta / (2 - max - min)
  end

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

  -- return math.floor(h * 360), s, l
  return h * 360, s, l
end

--- Converts an HSL triplet to RGB
-- (see http://homepages.cwi.nl/~steven/css/hsl.html).
--
-- @param H              hue (0-359)
-- @param S              saturation (0.0-1.0)
-- @param L              lightness (0.0-1.0)
-- @return               an R, G, and B component of RGB
util.hsl_to_rgb = function(h, s, L)
  if s == 0 then
    -- Achromatic result
    return L, L, L
  end

  -- h = (h % 360) / 360
  h = (h / 360) % 1

  local m1, m2
  if L <= 0.5 then
    m2 = L * (s + 1)
  else
    m2 = (L + s) - (L * s)
  end

  m1 = L * 2 - m2
  local diff = m2 - m1

  return clamp01(hue_to_rgb(m1, m2, diff, h + ONE_THIRD)),
    clamp01(hue_to_rgb(m1, m2, diff, h)),
    clamp01(hue_to_rgb(m1, m2, diff, h - ONE_THIRD))
end

util.hsl_to_rgb_string = function(H, S, L)
  local r, g, b = util.hsl_to_rgb(H, S, L)

  r = r * 255
  g = g * 255
  b = b * 255

  local rh = HEX_BYTE[math_floor(r)]
  local gh = HEX_BYTE[math_floor(g)]
  local bh = HEX_BYTE[math_floor(b)]
  if rh and gh and bh then
    return "#" .. rh .. gh .. bh
  end

  return string_format("#%02x%02x%02x", r, g, b)
end

util.clamp = function(val, min, max)
  if val >= min and val <= max then
    return val
  end
  if val < min then
    return min
  end
  if val > max then
    return max
  end
end

util.key_concat = function(t, str)
  local key_table = {}
  local index = 1

  for key, _ in pairs(t) do
    key_table[index] = key
    index = index + 1
  end

  table.sort(key_table)
  return table.concat(key_table, str)
end

util.between = function(val, low, high)
  assert(type(val) == "number", "can only pass numbers to between")
  return val >= low and val <= high
end

util.fmt_percent = function(val)
  assert(util.between(val, 0, 1), "percentages have to be between 0 and 1")
  return string.format("%0.2f%%", val * 100)
end

util.round = function(val)
  return math.floor(val + 0.5)
end

util.toHex = (function()
  local ok, bit = pcall(require, "bit")
  if ok then
    return bit.tohex
  else
    return function(num, width)
      if num == 0 then
        return string.rep("0", width)
      end

      local hexChars = "0123456789abcdef"
      local hex = ""
      local remainder
      while num > 0 do
        remainder = num % 16
        hex = string.sub(hexChars, remainder + 1, remainder + 1) .. hex
        num = math.floor(num / 16)
      end

      if #hex < width then
        hex = string.rep("0", width - #hex) .. hex
      end

      return hex
    end
  end
end)()

return util
