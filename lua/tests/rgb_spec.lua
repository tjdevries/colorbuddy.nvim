local RGB = require("colorbuddy.data.rgb")
local HSL = require("colorbuddy.data.hsl")
local util = require("colorbuddy.util")
local eq = assert.are.same

describe("RGB", function()
  it("should return 0s", function()
    local rgb = RGB:from_string("#000000")
    eq(rgb.r, 0)
    eq(rgb.g, 0)
    eq(rgb.b, 0)
  end)

  it("should return 1s", function()
    local rgb = RGB:from_string("#ffffff")
    eq(rgb.r, 1)
    eq(rgb.g, 1)
    eq(rgb.b, 1)
  end)

  it("should return some 1s", function()
    local rgb = RGB:from_string("#00ff09")
    eq(rgb.r, 0)
    eq(rgb.g, 1)
    eq(rgb.b, 9 / 255)
  end)

  it("should parse and format all 256 byte values in upper and lower case", function()
    for i = 0, 255 do
      local lower = string.format("#%02x%02x%02x", i, 255 - i, (i * 73) % 256)
      local upper = string.upper(lower)
      local rgb_l = RGB:from_string(lower)
      local rgb_u = RGB:from_string(upper)

      eq(i / 255, rgb_l.r)
      eq((255 - i) / 255, rgb_l.g)
      eq(((i * 73) % 256) / 255, rgb_l.b)
      eq(rgb_l.r, rgb_u.r)
      eq(rgb_l.g, rgb_u.g)
      eq(rgb_l.b, rgb_u.b)
      eq(lower, rgb_l:to_vim())
      eq(lower, rgb_u:to_vim())
    end
  end)

  it("should reject malformed hex strings", function()
    local bad_inputs = {
      "1234567",
      "#12345",
      "#1234567",
      "#12345g",
      "#12345G",
      "#12345/",
      "#12345:",
      "#12345@",
      "#12345`",
    }
    for _, bad in ipairs(bad_inputs) do
      assert.has.errors(function()
        RGB:from_string(bad)
      end)
      assert.has.errors(function()
        HSL:from_vim(bad)
      end)
    end
  end)

  it("should roundtrip HSL <-> RGB across hue sectors and boundaries", function()
    local samples = {
      "#000000",
      "#ffffff",
      "#808080",
      "#ff0000",
      "#ffff00",
      "#00ff00",
      "#00ffff",
      "#0000ff",
      "#ff00ff",
      "#15293e",
      "#325abd",
      "#f0c674",
      "#cc6666",
      "#81a2be",
    }
    for _, hex in ipairs(samples) do
      local hsl = HSL:from_vim(hex)
      eq(hex, hsl:to_vim())
      eq(hex, RGB:from_hsl(hsl):to_vim())

      local h, s, l = util.rgb_string_to_hsl(hex)
      local ur, ug, ub = util.hsl_to_rgb(h, s, l)
      local rgb = RGB:from_hsl(hsl)
      eq(rgb.r, ur)
      eq(rgb.g, ug)
      eq(rgb.b, ub)
      eq(string.format("#%02x%02x%02x", ur * 255, ug * 255, ub * 255), util.hsl_to_rgb_string(h, s, l))
    end

    -- Achromatic white wraps H == 360 -> 0
    eq(0, HSL:from_vim("#ffffff").H)
    eq(0, HSL:from_vim("#ffffff").S)
    eq(1, HSL:from_vim("#ffffff").L)

    -- Hue wrapping and lightness <= 0.5 vs > 0.5 branches
    for _, h in ipairs({ 0, 30, 60, 120, 180, 240, 300, 359, 360 }) do
      for _, l in ipairs({ 0, 0.25, 0.5, 0.75, 1 }) do
        local hsl = HSL:new(h, 0.8, l)
        local rgb = RGB:from_hsl(hsl)
        eq(rgb:to_vim(), hsl:to_vim())
      end
    end
  end)
end)
