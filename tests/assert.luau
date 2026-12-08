local Assert = {}

function Assert.equal(actual: any, expected: any, label: string?)
	if actual ~= expected then
		error(`{label or "value"}: expected {tostring(expected)}, got {tostring(actual)}`, 2)
	end
end

function Assert.isTrue(value: any, label: string?)
	Assert.equal(value, true, label)
end

function Assert.isFalse(value: any, label: string?)
	Assert.equal(value, false, label)
end

function Assert.throws(fn: () -> (), label: string?)
	if pcall(fn) then
		error(`{label or "function"}: expected an error`, 2)
	end
end

return Assert
