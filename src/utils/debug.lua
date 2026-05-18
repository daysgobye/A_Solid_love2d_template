local M = {}
local format = string.format
local rep = string.rep
local write = io.write
local colors = {
	reset = "\27[0m",
	number = "\27[31m",
	table = "\27[32m",
	string = "\27[33m",
	boolean = "\27[34m",
}

---Recursively print the table, if not table value is just printed.
---@param t any
---@param level? number
function M.pprint(t, level)
	level = level or 0
	if level == 0 then
		write(
			"Color Type Key: "
				.. colors.boolean
				.. "boolean "
				.. colors.number
				.. "number "
				.. colors.string
				.. "string "
				.. colors.table
				.. "table "
				.. colors.reset
				.. "\n"
		)
	end
	if type(t) == "table" then
		-- do not print new line on the level 0
		if level ~= 0 then
			write("\n")
		end
		write(rep("\t", level), "{\n")
		level = level + 1
		for key, value in pairs(t) do
			write(rep("\t", level) .. format("[%s%s%s] = ", colors[type(value)], key, colors.reset))
			M.pprint(value, level)
			write(",\n")
		end
		level = level - 1
		write(rep("\t", level), "}")
	else
		write(tostring(t))
	end
	if level == 0 then
		write("\n")
	end
end
return M
