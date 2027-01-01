#!/bin/sh
#
# tvheadend.sh - run tvheadend instead of Neutrino
#
# Called by /etc/init.d/start-app if /var/etc/.start-app says "tvheadend".
# Neutrino and tvheadend can not share the tuners, demuxers and CI slots, so
# Neutrino is not running meanwhile. Stays in the foreground and waits for the
# remote control: EXIT or MENU switch back to Neutrino, POWER powers off.

. /etc/init.d/globals
. /etc/init.d/functions

INIT=/etc/init.d/tvheadend
SWITCH=/usr/bin/tvheadend-switch

# getrc key codes
KEY_TIMEOUT=X
KEY_STANDBY=G
KEY_MENU=O
KEY_EXIT=P

[ -r /etc/default/tvheadend ] && . /etc/default/tvheadend

set_texts() {
	local ip port url

	ip=$(ip -4 addr show 2>/dev/null | sed -n 's/.*inet \([0-9.]*\).*/\1/p' | grep -v '^127\.' | head -n 1)
	port=${TVH_HTTP_PORT:-9981}
	url="http://${ip:-<box>}:${port}"

	# msgbox: ~n is a new line, ~a ~o ~u ~z are umlauts and sharp s
	if [ "$(get_setting language)" = "deutsch" ]; then
		TXT_TITLE="tvheadend"
		TXT_RUNNING="tvheadend l~auft, Neutrino ist beendet.~n~nWeboberfl~ache: ${url}~n~nZur~uck zu Neutrino: EXIT oder MENU~nAusschalten: POWER"
		TXT_BACK="Zur~uck zu Neutrino wechseln?~n~ntvheadend wird beendet."
		TXT_POWEROFF="Box ausschalten?~n~nNach dem Einschalten startet wieder tvheadend."
		TXT_FAILED="tvheadend konnte nicht gestartet werden.~nNeutrino wird gestartet."
		TXT_DIED="tvheadend wurde unerwartet beendet.~nNeutrino wird gestartet."
		TXT_YES="Ja"
		TXT_NO="Nein"
	else
		TXT_TITLE="tvheadend"
		TXT_RUNNING="tvheadend is running, Neutrino has been stopped.~n~nWeb interface: ${url}~n~nBack to Neutrino: EXIT or MENU~nPower off: POWER"
		TXT_BACK="Switch back to Neutrino?~n~ntvheadend will be stopped."
		TXT_POWEROFF="Power off the box?~n~ntvheadend starts again after power on."
		TXT_FAILED="tvheadend failed to start.~nStarting Neutrino."
		TXT_DIED="tvheadend stopped unexpectedly.~nStarting Neutrino."
		TXT_YES="Yes"
		TXT_NO="No"
	fi
}

have() {
	type "$1" >/dev/null 2>&1
}

# show a message without buttons for $2 seconds
show_popup() {
	have msgbox || return 0
	msgbox title="$TXT_TITLE" popup="$1" timeout="${2:-10}" hide=1 >/dev/null 2>&1
}

# ask a yes/no question, "no" is preselected; exit status 0 means yes
ask() {
	have msgbox || return 0
	msgbox title="$TXT_TITLE" msg="$1" select="$TXT_YES,$TXT_NO" default=2 timeout=30 >/dev/null 2>&1
	[ $? -eq 1 ]
}

# wait up to two seconds for a key and print its getrc code
wait_key() {
	if have getrc; then
		getrc timeout=2000 2>/dev/null
	else
		sleep 2
		echo $KEY_TIMEOUT
	fi
}

selected() {
	"$SWITCH" selected
}

# back to Neutrino: start-app starts it if we end with an error
fail() {
	LOGERROR "$1, back to Neutrino"
	"$SWITCH" reset
	show_popup "$2" 10
	exit 1
}

# Neutrino may still be about to quit; it has to release the tuners first
wait_for_neutrino() {
	local i=0

	while pidof neutrino >/dev/null; do
		if [ $i -ge 20 ]; then
			LOGWARN "Neutrino did not quit in time, killing it"
			kill -KILL $(pidof neutrino) 2>/dev/null
			sleep 1
			break
		fi
		sleep 1
		i=$((i + 1))
	done
}

wait_for_neutrino
set_texts

# tvheadend has no video output; show the boot logo instead of a black screen
have showiframe.sh && showiframe.sh bootlogo.m2v >/dev/null 2>&1

"$INIT" start
sleep 2
"$INIT" status >/dev/null 2>&1 || fail "tvheadend failed to start" "$TXT_FAILED"

display_msg "TVHEADEND"
show_popup "$TXT_RUNNING" 20

while selected; do
	"$INIT" status >/dev/null 2>&1 || fail "tvheadend stopped unexpectedly" "$TXT_DIED"

	case "$(wait_key)" in
		"$KEY_TIMEOUT"|"")
			# nothing pressed
		;;
		"$KEY_EXIT"|"$KEY_MENU")
			ask "$TXT_BACK" && "$SWITCH" release
		;;
		"$KEY_STANDBY")
			if ask "$TXT_POWEROFF"; then
				"$INIT" stop
				poweroff
				exit 0
			fi
		;;
		*)
			# any other key shows how to get back
			show_popup "$TXT_RUNNING" 20
		;;
	esac
done

LOGINFO "switching from tvheadend back to Neutrino"
"$INIT" stop
exit 0
