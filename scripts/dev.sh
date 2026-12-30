#!/usr/bin/env bash
# Starts the daily dev loop. Safe to run any number of times:
#   1. runs setup.sh if tools or packages are missing, or wally.lock changed,
#   2. keeps the Rojo Studio plugin at the Rojo version rokit.toml pins,
#   3. runs `rojo serve` unless this checkout is already being served.
# Checkouts share port 34872 by default. Record the checkout and Rojo session so we can
# identify the served files. ROJO_PORT and ROJO_OWNER_DIR allow isolated dev loops.
# VS Code runs it when the folder opens (.vscode/tasks.json); Claude Code runs it when a
# session starts (SessionStart hook in .claude/settings.json).
# Usage: bash scripts/dev.sh               serve in the foreground
#        bash scripts/dev.sh --background  serve detached, logging to rojo-serve.log
#        --require-checkout fails if the current checkout cannot be confirmed
#        --take-over replaces a confirmed same-project server after coordinating with its user
set -uo pipefail
cd -P "$(dirname "$0")/.." || exit 1

background=0
take_over=0
require_checkout=0
for arg in "$@"; do
	case "$arg" in
	--background) background=1 ;;
	--take-over) take_over=1 ;;
	--require-checkout) require_checkout=1 ;;
	*) echo "Unknown option '$arg'." >&2; exit 2 ;;
	esac
done
port="${ROJO_PORT:-34872}"
if ! [[ "$port" =~ ^[1-9][0-9]{0,4}$ ]] || ((port > 65535)); then
	echo "ROJO_PORT must be a port number from 1 to 65535." >&2
	exit 2
fi
project="$(sed -n 's/^[[:space:]]*"name":[[:space:]]*"\([^"]*\)".*/\1/p' default.project.json)"
case "$project" in
"" | */* | *\\* | *$'\n'*)
	echo "Expected one project name in default.project.json." >&2
	exit 1
	;;
esac
here="$(pwd -W 2>/dev/null || pwd)"
owner_dir="${ROJO_OWNER_DIR:-$HOME/.cache/rojo-serve}"
owner_file="$owner_dir/$project-$port"
lock_dir="$owner_dir/$port.lock"
platform="$(uname -s)"

if ! command -v rokit >/dev/null 2>&1; then
	echo "Rokit is not installed, so the dev loop can't start. Install it from https://github.com/rojo-rbx/rokit, then reopen the folder."
	exit 1
fi

if [ ! -d Packages ] || [ ! -f globalTypes.d.luau ] || [ wally.lock -nt Packages ] || ! rojo --version >/dev/null 2>&1; then
	echo "Installing tools and packages (scripts/setup.sh)..."
	if ! bash scripts/setup.sh </dev/null; then
		echo "Setup failed. Run 'bash scripts/setup.sh' once in a terminal: Rokit may need you to trust the tools."
		exit 1
	fi
fi

# Studio loads plugins from this folder. The stamp records which Rojo version installed the plugin,
# so the plugin is rewritten only when that version changes (rewriting it reloads it in Studio).
case "$platform" in
MINGW* | MSYS* | CYGWIN*) plugins="${LOCALAPPDATA:-}/Roblox/Plugins" ;;
Darwin) plugins="$HOME/Documents/Roblox/Plugins" ;;
*) plugins="" ;;
esac
if [ -n "$plugins" ] && [ -d "$(dirname "$plugins")" ]; then
	stamp="$(dirname "$plugins")/rojo-plugin-version.txt"
	want="$(rojo --version)"
	if [ ! -f "$plugins/RojoManagedPlugin.rbxm" ] || [ "$(cat "$stamp" 2>/dev/null)" != "$want" ]; then
		rojo plugin install >/dev/null 2>&1 && echo "$want" >"$stamp" &&
			echo "Installed the $want Studio plugin. Studio loads it the next time it starts."
	fi
fi

# Rojo's /api/rojo answers in MessagePack. Match the named string fields including
# their wire lengths, so a UUID or project name elsewhere in the response cannot match.
project_field() {
	local LC_ALL=C length
	length=${#project}
	if ((length < 32)); then
		printf '\253projectName%b%s' "\\$(printf '%03o' $((160 + length)))" "$project"
	elif ((length <= 255)); then
		printf '\253projectName\331%b%s' "\\$(printf '%03o' "$length")" "$project"
	else
		return 1
	fi
}

expected_project="$(project_field)" || exit 1
rojo_session() {
	local LC_ALL=C info
	local session_field=$'\251sessionId\331\044' session
	local uuid='^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
	info="$(curl -q --noproxy '*' -fsS --max-time 2 --max-filesize 4096 -w '\n%{content_type}' \
		"http://127.0.0.1:$port/api/rojo" 2>/dev/null | LC_ALL=C tr '\0' '\001')" || return 1
	[[ "$info" == *$'\napplication/msgpack' && "$info" == *"$expected_project"* &&
		"$info" == *"$session_field"* ]] || return 1
	session="${info#*"$session_field"}"
	session="${session:0:36}"
	[[ "$session" =~ $uuid ]] && printf '%s\n' "$session"
}

port_open() { (: >/dev/tcp/127.0.0.1/"$port") 2>/dev/null; }

owner() {
	local path recorded_session
	[ -f "$owner_file" ] || return 1
	{ IFS= read -r path && IFS= read -r recorded_session; } <"$owner_file" || return 1
	[[ "${recorded_session%$'\r'}" == "$1" ]] && printf '%s\n' "${path%$'\r'}"
}

same_checkout() {
	local recorded="$1" current="$here"
	case "$platform" in
	MINGW* | MSYS* | CYGWIN*)
		recorded="$(printf '%s' "${recorded//\\//}" | tr '[:upper:]' '[:lower:]')"
		current="$(printf '%s' "$current" | tr '[:upper:]' '[:lower:]')"
		;;
	esac
	[[ "$recorded" == "$current" ]]
}

listener_pid() {
	case "$platform" in
	MINGW* | MSYS* | CYGWIN*)
		netstat -ano -p tcp | awk -v addr="127.0.0.1:$port" '$2 == addr && $3 == "0.0.0.0:0" { print $5 + 0 }' | sort -u
		;;
	*) lsof -nP -a -t -i4TCP@"127.0.0.1:$port" -sTCP:LISTEN 2>/dev/null | sort -u ;;
	esac
}

stop_server() {
	local pid
	pid="$(listener_pid)" || return 1
	# Revalidate the session against a single listener immediately before signaling it.
	[[ "$pid" =~ ^[1-9][0-9]*$ && "$(rojo_session)" == "$1" &&
		"$(listener_pid)" == "$pid" ]] || return 1
	case "$platform" in
	MINGW* | MSYS* | CYGWIN*) taskkill //PID "$pid" //F >/dev/null 2>&1 || return 1 ;;
	*) kill "$pid" || return 1 ;;
	esac
	for _ in $(seq 40); do
		port_open || return 0
		sleep 0.25
	done
	return 1
}

# Keep the probe, launch and owner write together across checkouts on this port.
# A forced exit can skip the EXIT trap. Give older launchers (which left an
# empty directory) and the foreground recorder time to finish before recovery.
lock_marker="$lock_dir/launcher-$$"
recover_lock() {
	local marker pid
	[[ -d "$lock_dir" && ! -L "$lock_dir" ]] || return 1
	[[ -n "$(find "$lock_dir" -maxdepth 0 -type d -mmin +10 -print 2>/dev/null)" ]] || return 1
	for marker in "$lock_dir"/launcher-*; do
		[[ -f "$marker" && ! -L "$marker" ]] || continue
		pid="${marker##*-}"
		[[ "$marker" == "$lock_dir/launcher-$pid" && "$pid" =~ ^[1-9][0-9]*$ ]] || return 1
		kill -0 "$pid" 2>/dev/null && return 1
		rm -f "$marker" || return 1
	done
	# Never remove unexpected contents or a new launcher's marker.
	rmdir "$lock_dir" 2>/dev/null
}

release_lock() {
	rm -f "$lock_marker"
	rmdir "$lock_dir" 2>/dev/null
}

acquire_lock() {
	local deadline=$((SECONDS + 30))
	mkdir -p "$owner_dir" || return 1
	if ! mkdir "$lock_dir" 2>/dev/null; then
		recover_lock || :
		until mkdir "$lock_dir" 2>/dev/null; do
			# Claude waits for --background before accepting the first prompt.
			if (( (background && !take_over && !require_checkout) || SECONDS >= deadline )); then
				echo "Rojo startup is busy on port $port. Cannot confirm this checkout. Retry after the other launcher finishes." >&2
				return 1
			fi
			sleep 0.25
		done
	fi
	# Two recoveries can race between mkdir and writing the marker.
	( set -C; : >"$lock_marker" ) || return 1
	set -- "$lock_dir"/launcher-*
	if [[ $# != 1 || "$1" != "$lock_marker" ]]; then
		release_lock
		echo "Another launcher is starting Rojo on port $port." >&2
		return 1
	fi
}

acquire_lock || exit 1
trap release_lock EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

session="$(rojo_session)"
if [ -n "$session" ]; then
	served="$(owner "$session")"
	if same_checkout "$served"; then
		echo "Rojo is already serving this checkout ($here) on localhost:$port."
		exit 0
	fi
	if [ "$take_over" = 0 ]; then
		echo "WARNING: Rojo on localhost:$port serves '$project' from ${served:-an unknown checkout}. Cannot confirm $here."
		echo "To serve this checkout instead, run: bash scripts/dev.sh --background --take-over"
		exit "$require_checkout"
	fi
	echo "Stopping the Rojo server for ${served:-another checkout} on localhost:$port..."
	if ! stop_server "$session"; then
		echo "Could not stop the confirmed Rojo listener on localhost:$port. Check the listener and retry." >&2
		exit 1
	fi
elif port_open; then
	echo "Port $port is already in use and does not answer as Rojo for '$project'. Leaving the listener running." >&2
	exit 1
fi

record_when_ready() {
	local launched="${1:-}" ready_session
	for _ in $(seq 40); do
		[ -z "$launched" ] || kill -0 "$launched" 2>/dev/null || return 1
		if ready_session="$(rojo_session)"; then
			[ -z "$launched" ] || kill -0 "$launched" 2>/dev/null || return 1
			printf '%s\n%s\n' "$here" "$ready_session" >"$lock_marker" &&
				mv -f "$lock_marker" "$owner_file"
			return
		fi
		sleep 0.25
	done
	return 1
}

if [ "$background" = 0 ]; then
	# Give the startup lock to the recorder while Rojo takes over the foreground shell.
	# On Git Bash, exec can give the new program a different PID.
	(
		trap release_lock EXIT
		record_when_ready || echo "Could not record the foreground Rojo session." >&2
	) &
	trap - EXIT
	exec rojo serve default.project.json --port "$port"
fi
nohup rojo serve default.project.json --port "$port" >rojo-serve.log 2>&1 </dev/null &
if record_when_ready "$!"; then
	echo "Started rojo serve for '$project' from $here on localhost:$port (log: rojo-serve.log)."
	if [ "$take_over" = 1 ]; then
		echo "To use this server from Studio, click Connect in the Rojo widget."
	fi
	exit 0
fi
echo "Could not confirm this Rojo session. See rojo-serve.log." >&2
exit 1
