local uname = vim.uv.os_uname()
-- Avoid stale Mason binaries, which can take precedence on PATH.
local executable = uname.sysname == "Linux" and uname.machine == "aarch64" and "/usr/bin/clangd" or "clangd"
local cmd = { executable, "--background-index" }
local idf_tools_path = vim.fn.expand(vim.env.IDF_TOOLS_PATH or "~/.espressif")

if vim.uv.fs_stat(idf_tools_path .. "/tools") then
	local query_drivers = {
		idf_tools_path .. "/tools/xtensa-*/**/bin/*",
		idf_tools_path .. "/tools/riscv32-esp-elf/**/bin/*",
	}

	table.insert(cmd, "--query-driver=" .. table.concat(query_drivers, ","))
end

---@type vim.lsp.Config
return {
	cmd = cmd,
}
