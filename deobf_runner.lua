-- Deobfuscation runner: hooks load/loadstring to capture decoded source

-- Minimal safe environment shims
local captured = nil
local orig_load = load
local orig_loadstring = loadstring
local orig_loadfile = loadfile
local orig_io = io

local function dump_and_stub(src)
	-- capture the decoded script and return a no-op function so the obfuscated
	-- loader can "call" it without executing the real payload
	captured = src
	return function() end
end

-- Shadow dangerous globals and provide our hooks
loadstring = dump_and_stub
load = dump_and_stub
require = nil
io = nil
os = nil
debug = nil
dofile = nil
-- keep loadfile usable for our own reading
loadfile = orig_loadfile
newproxy = function()
	return {}
end

-- Execute the obfuscated script from obf.lua inside pcall
local ok, err = pcall(function()
	local f, lerr = orig_loadfile and orig_loadfile("obf.lua") or loadfile("obf.lua")
	if not f then error(lerr) end
	return f()
end)

-- Write out the captured script if present
if captured and type(captured) == "string" and #captured > 0 then
	local fh
	if orig_io and orig_io.open then
		fh = orig_io.open("extracted.lua", "wb")
	end
	if fh then
		fh:write(captured)
		fh:close()
		print("extracted.lua written (" .. #captured .. " bytes)")
	else
		print("Captured payload (first 512 bytes):\n" .. captured:sub(1, 512))
	end
else
	if not ok then
		print("Runner error: " .. tostring(err))
	else
		print("No payload captured. The obfuscator may not use load/loadstring.")
	end
end

