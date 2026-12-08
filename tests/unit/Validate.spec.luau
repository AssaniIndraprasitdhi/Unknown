local Assert = require("../assert")
local Validate = require("../../src/ReplicatedStorage/Shared/Validate")

local NAN = 0 / 0

return {
	["boolean"] = function()
		Assert.isTrue(Validate.boolean(true), "true")
		Assert.isTrue(Validate.boolean(false), "false")
		Assert.isFalse(Validate.boolean(nil), "nil")
		Assert.isFalse(Validate.boolean(1), "number")
		Assert.isFalse(Validate.boolean("true"), "string")
	end,

	["finiteNumber rejects NaN and infinity"] = function()
		Assert.isTrue(Validate.finiteNumber(1.5), "1.5")
		Assert.isFalse(Validate.finiteNumber(NAN), "nan")
		Assert.isFalse(Validate.finiteNumber(math.huge), "inf")
		Assert.isFalse(Validate.finiteNumber(-math.huge), "-inf")
		Assert.isFalse(Validate.finiteNumber("1"), "string")
	end,

	["numberInRange is inclusive"] = function()
		local inRange = Validate.numberInRange(0, 10)
		Assert.isTrue(inRange(0), "min")
		Assert.isTrue(inRange(10), "max")
		Assert.isFalse(inRange(-0.01), "below")
		Assert.isFalse(inRange(10.01), "above")
		Assert.isFalse(inRange(NAN), "nan")
	end,

	["integerInRange rejects fractions"] = function()
		local slot = Validate.integerInRange(1, 3)
		Assert.isTrue(slot(1), "1")
		Assert.isTrue(slot(3), "3")
		Assert.isFalse(slot(2.5), "2.5")
		Assert.isFalse(slot(0), "0")
		Assert.isFalse(slot(4), "4")
		Assert.isFalse(slot(math.huge), "inf")
	end,

	["stringMaxLength"] = function()
		local short = Validate.stringMaxLength(4)
		Assert.isTrue(short(""), "empty")
		Assert.isTrue(short("abcd"), "max")
		Assert.isFalse(short("abcde"), "too long")
		Assert.isFalse(short(5), "number")
		Assert.isFalse(short("\255\255"), "invalid utf8")
	end,

	["oneOf"] = function()
		local slot = Validate.oneOf({ "Primary", "Secondary" })
		Assert.isTrue(slot("Primary"), "Primary")
		Assert.isFalse(slot("primary"), "case")
		Assert.isFalse(slot(nil), "nil")
	end,

	["instanceOf rejects non-instances"] = function()
		local isPart = Validate.instanceOf("BasePart")
		Assert.isFalse(isPart(nil), "nil")
		Assert.isFalse(
			isPart({
				IsA = function()
					return true
				end,
			}),
			"spoofed table"
		)
		Assert.isFalse(isPart("Part"), "string")
	end,
}
