-- TODO: Switch over to `.base` and use HSL directly

local log = require("colorbuddy.log")
local util = require("colorbuddy.util")
local HSL = require("colorbuddy.data.hsl")
local RGB = require("colorbuddy.data.rgb")

local math_sqrt = math.sqrt
local hsl_to_rgb_values = RGB._hsl_to_rgb_values

local function clamp01(val)
  if val < 0 then
    return 0
  end
  if val > 1 then
    return 1
  end
  return val
end

local operator_intensity = function(operator)
  local doit
  if operator == "-" then
    doit = function(origin, mixin, intensity)
      return clamp01(origin - (intensity * mixin))
    end
  elseif operator == "+" then
    doit = function(origin, mixin, intensity)
      return clamp01(origin + (intensity * mixin))
    end
  else
    return nil
  end

  --- Modifier function
  ---@param hsl ColorbuddyHSL
  ---@param operand ColorbuddyColor
  ---@param intensity number|nil
  ---@return ColorbuddyHSL
  return function(hsl, operand, intensity)
    if operand == nil then
      return hsl
    end

    if intensity == nil then
      intensity = 1.0
    end

    local h1 = assert(hsl.H, "Must have H")
    local s1 = assert(hsl.S, "Must have S")
    local l1 = assert(hsl.L, "Must have L")
    local or1, og1, ob1 = hsl_to_rgb_values(h1, s1, l1)

    local operand_hsl = operand:to_hsl()
    local h2 = assert(operand_hsl.H, "Must have H")
    local s2 = assert(operand_hsl.S, "Must have S")
    local l2 = assert(operand_hsl.L, "Must have L")
    local mr, mg, mb = hsl_to_rgb_values(h2, s2, l2)

    return HSL:_from_rgb_values(
      doit(or1, mr, intensity),
      doit(og1, mg, intensity),
      doit(ob1, mb, intensity)
    )
  end
end

-- Modifier table
-- Must have signature of (ColorbuddyHSL, ...)
-- and then return ColorbuddyHSL

local modifiers = {}

--- Darken a color
---@param hsl ColorbuddyHSL
---@param amount number|nil: Amount to darken
---@return ColorbuddyHSL
modifiers.dark = function(hsl, amount)
  if amount == nil then
    amount = 0.1
  end

  local l = hsl.L - amount
  if l < 0 then
    l = 0
  end
  return HSL:new(hsl.H, hsl.S, l)
end

--- Lighten a color
---@param hsl ColorbuddyHSL
---@param amount number|nil: Amount to lighten
---@return ColorbuddyHSL
modifiers.light = function(hsl, amount)
  if amount == nil then
    amount = 0.1
  end

  local l = hsl.L + amount
  if l > 1 then
    l = 1
  end
  return HSL:new(hsl.H, hsl.S, l)
end

--- Lighten a color
---@param hsl ColorbuddyHSL
---@param amount number|nil: Amount to saturate
---@return ColorbuddyHSL
modifiers.saturate = function(hsl, amount)
  if amount == nil then
    amount = 0.1
  end

  return HSL:new(hsl.H, clamp01(hsl.S + amount), hsl.L)
end

modifiers.subtract = operator_intensity("-")
modifiers.add = operator_intensity("+")

modifiers.negative = function(hsl)
  local h = assert(hsl.H, "Must have H")
  local s = assert(hsl.S, "Must have S")
  local l = assert(hsl.L, "Must have L")
  local r, g, b = hsl_to_rgb_values(h, s, l)
  return HSL:_from_rgb_values(1 - r, 1 - g, 1 - b)
end

---comment
---@param left ColorbuddyHSL
---@param right ColorbuddyHSL
---@return ColorbuddyHSL
modifiers.average = function(left, right)
  local h1 = assert(left.H, "Must have H")
  local s1 = assert(left.S, "Must have S")
  local l1 = assert(left.L, "Must have L")
  local r1, g1, b1 = hsl_to_rgb_values(h1, s1, l1)

  local h2 = assert(right.H, "Must have H")
  local s2 = assert(right.S, "Must have S")
  local l2 = assert(right.L, "Must have L")
  local r2, g2, b2 = hsl_to_rgb_values(h2, s2, l2)

  r1 = r1 * 255
  g1 = g1 * 255
  b1 = b1 * 255
  r2 = r2 * 255
  g2 = g2 * 255
  b2 = b2 * 255

  local r_average = math_sqrt((r1 * r1 + r2 * r2) * 0.5) / 255
  local g_average = math_sqrt((g1 * g1 + g2 * g2) * 0.5) / 255
  local b_average = math_sqrt((b1 * b1 + b2 * b2) * 0.5) / 255

  return HSL:_from_rgb_values(r_average, g_average, b_average)
end

modifiers.complement = function(hsl)
  return HSL:new((180 + hsl.H) % 360, hsl.S, hsl.L)
end

return {
  modifiers = modifiers,
}
