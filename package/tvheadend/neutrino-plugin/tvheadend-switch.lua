--[[
	tvheadend-switch - hand the receiver over from Neutrino to tvheadend

	Neutrino and tvheadend can not share the tuners, demuxers and CI
	slots. After a confirmation this plugin calls "tvheadend-switch
	request": Neutrino quits and /etc/init.d/start-app runs
	tvheadend instead, until the user presses EXIT or MENU on the
	remote control.

	Copyright (C) 2026 vanhofen

	License: GPL

	This program is free software; you can redistribute it and/or
	modify it under the terms of the GNU General Public License as
	published by the Free Software Foundation; either version 2 of the
	License, or (at your option) any later version.

	This program is distributed in the hope that it will be useful,
	but WITHOUT ANY WARRANTY; without even the implied warranty of
	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
	General Public License for more details.
]]

local version = "v1.0"

local switch_tool = "/usr/bin/tvheadend-switch"
local tvheadend_bin = "/usr/bin/tvheadend"

local locale = {}
locale["deutsch"] = {
	title = "Zu tvheadend wechseln",
	question = "Neutrino beenden und den Receiver an tvheadend übergeben?\n\n" ..
		"tvheadend bekommt die Tuner und CI-Slots. Solange tvheadend läuft, " ..
		"ist Neutrino beendet: Laufende Aufnahmen brechen ab, Timer von Neutrino " ..
		"werden nicht ausgeführt.\n\n" ..
		"Zurück zu Neutrino: Taste EXIT oder MENU.\n" ..
		"tvheadend startet auch nach einem Neustart wieder, bis Du zurückwechselst.",
	switching = "Neutrino wird beendet, tvheadend startet ...",
	not_installed = "tvheadend ist in diesem Image nicht installiert.",
	failed = "Der Wechsel zu tvheadend ist fehlgeschlagen.\n\n" ..
		"Startet /etc/inittab das Script /etc/init.d/start-app?",
}
locale["english"] = {
	title = "Switch to tvheadend",
	question = "Quit Neutrino and hand the receiver over to tvheadend?\n\n" ..
		"tvheadend gets the tuners and CI slots. As long as tvheadend is running, " ..
		"Neutrino is stopped: running recordings are aborted, Neutrino's timers " ..
		"do not fire.\n\n" ..
		"Back to Neutrino: EXIT or MENU key.\n" ..
		"tvheadend also starts again after a reboot until you switch back.",
	switching = "Stopping Neutrino, starting tvheadend ...",
	not_installed = "tvheadend is not installed in this image.",
	failed = "Switching to tvheadend failed.\n\n" ..
		"Does /etc/inittab run /etc/init.d/start-app?",
}

local function exists(file)
	return fh:exist(file, "f")
end

-- os.execute() returns a number in Lua 5.1/LuaJIT and true/nil in Lua 5.2+
local function execute(cmd)
	local ret = os.execute(cmd)
	return ret == true or ret == 0
end

local function hint(text, icon, seconds)
	local h = hintbox.new { title = locale[lang].title, icon = icon, text = text }
	h:paint()
	execute("sleep " .. seconds)
	h:hide()
end

local function init()
	n = neutrino()
	fh = filehelpers.new()

	local tuxbox_config = "/var/tuxbox/config"
	if DIR and DIR.CONFIGDIR then
		tuxbox_config = DIR.CONFIGDIR
	end

	local neutrino_conf = configfile.new()
	neutrino_conf:loadConfig(tuxbox_config .. "/neutrino.conf")
	lang = neutrino_conf:getString("language", "english")
	if locale[lang] == nil then
		lang = "english"
	end
end

local function main()
	if not exists(switch_tool) or not exists(tvheadend_bin) then
		hint(locale[lang].not_installed, "error", 3)
		return
	end

	local res = messagebox.exec {
		title = locale[lang].title .. " " .. version,
		icon = "info",
		text = locale[lang].question,
		timeout = 0,
		default = "no",
		buttons = { "yes", "no" }
	}
	if res ~= "yes" then
		return
	end

	if not execute(switch_tool .. " request >/dev/null 2>&1") then
		hint(locale[lang].failed, "error", 5)
		return
	end

	-- tvheadend-switch stops Neutrino a moment after we have returned
	hint(locale[lang].switching, "info", 1)
end

init()
main()
