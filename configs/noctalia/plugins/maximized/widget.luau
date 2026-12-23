--!nonstrict
-- Shows MAX while the focused window is maximized. Hyprland's activewindow
-- `fullscreen` field: 0 = none, 1 = maximized, 2 = fullscreen. Polled once a
-- second, like the old Waybar module.

barWidget.setText("MAX")
barWidget.setColor("primary")
barWidget.setTooltip("Window maximized")
barWidget.setVisible(false)

local pending = false

function update()
    noctalia.setUpdateInterval(1000)
    if pending then
        return
    end
    pending = true
    noctalia.runAsync({ "hyprctl", "activewindow", "-j" }, function(result)
        pending = false
        local state = result.exitCode == 0 and result.stdout:match('"fullscreen":%s*(%d)')
        barWidget.setVisible(state == "1")
    end)
end
