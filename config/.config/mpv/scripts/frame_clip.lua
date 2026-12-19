-- 抓当前帧：按 mpv 自己的命名规则存 PNG，同时复制到系统剪切板。
--
-- 为什么不用 mpv 内置的 `screenshot` 绑定：内置命令只写文件，拿不到它生成的
-- 文件名（--screenshot-template 里带日期/计数），没法再把文件喂给 xclip。
-- 这里自己起名，`screenshot-to-file` 完成后（异步回调）再 `run xclip`：
-- `run` 是 detach 的，所以 mpv 退出后 xclip 仍活着继续提供剪切板内容。
-- 需要 xclip（apt install xclip）；没有的话只存文件。

local next_index = 0

local function shot_path()
    local dir = mp.get_property("working-directory") or "/tmp"
    while true do
        next_index = next_index + 1
        local p = string.format("%s/mpv-shot%04d.png", dir, next_index)
        local f = io.open(p, "r")
        if f then
            f:close()          -- 已存在，跳下一个序号
        else
            return p
        end
    end
end

local function capture()
    local path = shot_path()
    mp.command_native_async({"screenshot-to-file", path, "video"}, function(ok, _res, err)
        if not ok then
            mp.osd_message("抓帧失败：" .. tostring(err), 3)
            return
        end
        mp.commandv("run", "xclip", "-selection", "clipboard", "-t", "image/png", "-i", path)
        mp.osd_message("已抓帧并复制到剪切板\n" .. path, 2)
    end)
end

-- 键名留空：按键绑定统一写在 input.conf（`= script-binding frame_clip/capture`）。
-- 注意 mpv 会把脚本文件名里的 `-` 换成 `_` 当脚本名，所以文件名用下划线。
mp.add_key_binding(nil, "capture", capture)
