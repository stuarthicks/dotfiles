local token = vim.env.OSC7577_TOKEN
if not token or #vim.api.nvim_list_uis() == 0 then
  return
end
vim.env.OSC7577_TOKEN = nil

local uv = vim.uv
local ppid = uv.os_getppid()
local dir = vim.fn.stdpath("state") .. "/sessions"
local file = dir .. "/" .. ppid .. ".vim"

local function encode(text)
  return vim.base64.encode(text)
end

local function send(fields)
  local body = ("pid=%d:time=%d:%s"):format(ppid, os.time(), fields)
  local mac = vim.fn.sha256(body .. ":" .. token)
  local tty = io.open("/dev/tty", "w")
  local out = tty or io.stderr
  out:write("\27]7577;", body, ":mac=", mac, "\27\\")
  out:flush()
  if tty then
    tty:close()
  end
end

local function save()
  vim.fn.mkdir(dir, "p")
  if pcall(vim.cmd, "mksession! " .. vim.fn.fnameescape(file)) then
    local argv = table.concat({ encode("nvim"), encode("-S"), encode(file) }, ",")
    send("argv=" .. argv)
  end
end

vim.o.sessionoptions = "blank,buffers,curdir,folds,help,tabpages,winsize"

vim.api.nvim_create_autocmd("VimEnter", {
  callback = save,
})

vim.api.nvim_create_autocmd("VimLeavePre", {
  callback = save,
})

local timer = uv.new_timer()
timer:start(30000, 30000, vim.schedule_wrap(save))

vim.api.nvim_create_autocmd("VimLeave", {
  callback = function()
    timer:stop()
  end,
})
