#!/usr/bin/env bash
# Apply shortcuts to the running Plasma session over D-Bus, as KWin overwrites
# edits to kglobalshortcutsrc.
#   shortcuts.sh [FILE]           apply; FILE is shortcuts.conf by default
#   shortcuts.sh --check [FILE]   only report problems
source "$(dirname "$0")/../lib/common.sh"
need busctl jq

check=""
if [[ "${1:-}" == --check ]]; then check=1; shift; fi
file="${1:-$ROOT/kde/shortcuts.conf}"

declare -A MODIFIERS=([Shift]=0x02000000 [Ctrl]=0x04000000 [Alt]=0x08000000 [Meta]=0x10000000)
declare -A KEYS=(
    [Esc]=0x01000000 [Return]=0x01000004 [Left]=0x01000012 [Up]=0x01000013
    [Right]=0x01000014 [Down]=0x01000015 [PgUp]=0x01000016 [PgDown]=0x01000017
    [Space]=0x20 [Search]=0x01000092 [ScreenSaver]=0x010000BA
)
for n in {1..12}; do KEYS[F$n]=$((0x01000030 + n - 1)); done

# Sets $code.
parse_key() {
    local parts key mod
    IFS=+ read -ra parts <<<"$1"
    key="${parts[-1]}"
    unset 'parts[-1]'
    if [[ -n "${KEYS[$key]:-}" ]]; then
        code=$((KEYS[$key]))
    elif ((${#key} == 1)); then
        printf -v code '%d' "'${key^^}"
    else
        die "$file: unknown key: $1"
    fi
    for mod in "${parts[@]}"; do
        [[ -n "${MODIFIERS[$mod]:-}" ]] || die "$file: unknown key: $1"
        code=$((code | MODIFIERS[$mod]))
    done
}

# Targets are "component|action"; wanted holds their key codes.
targets=()
declare -A wanted names owners
while IFS='|' read -r component action keys rest; do
    target="$component|$action"
    [[ -n "$keys" && -z "$rest" ]] || die "$file: expected component | action | keys: $target"
    [[ ! -v wanted[$target] ]] || die "$file: $target is listed twice"
    targets+=("$target")
    wanted[$target]=""
    [[ "$keys" != none ]] || continue
    IFS=', ' read -ra list <<<"$keys"
    for name in "${list[@]}"; do
        parse_key "$name"
        [[ ! -v owners[$code] ]] || die "$file: $name is already used by ${owners[$code]}"
        owners[$code]="$target"
        names[$code]="$name"
        wanted[$target]+="$code "
    done
done < <(sed -E 's/[[:space:]]*\|[[:space:]]*/|/g; s/^[[:space:]]+//; s/[[:space:]]+$//; /^(#|$)/d' "$file")

accel() {
    busctl --user --json=short call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel "$@"
}

# The four-part ids of every action Plasma knows.
declare -A known
load_known() {
    local component id
    known=()
    while IFS= read -r component; do
        while IFS= read -r id; do
            known[$(cut -d$'\x1f' -f1,2 --output-delimiter='|' <<<"$id")]="$id"
        done < <(accel allActionsForComponent as 4 "$component" "" "" "" | jq -r '.data[0][] | join("\u001f")')
    done < <(accel allMainComponents | jq -r '.data[0][][0]')
}

# Sets $id to the action's id, as busctl arguments.
action_id() {
    local component="${1%%|*}" action="${1#*|}"
    # The extra separator keeps an empty last field.
    IFS=$'\x1f' read -ra id <<<"${known[$1]:-$component$'\x1f'$action$'\x1f'$component$'\x1f'$action}"$'\x1f'
    id=(4 "${id[@]}")
}

# set_keys METHOD SIGNATURE TARGET CODES [FLAGS]
set_keys() {
    local id code codes sequences
    action_id "$3"
    read -ra codes <<<"$4"
    sequences=("${#codes[@]}")
    for code in "${codes[@]}"; do sequences+=(4 "$code" 0 0 0); done
    accel "$1" "$2" "${id[@]}" "${sequences[@]}" "${@:5}" >/dev/null
}

current_keys() {
    local id
    [[ -v known[$1] ]] || return 0
    action_id "$1"
    accel shortcutKeys as "${id[@]}" | jq -r '.data[0][][0][0]'
}

holder() {
    local target
    while IFS= read -r target; do
        [[ -v wanted[$target] ]] || { echo "$target"; return; }
    done < <(accel getGlobalShortcutsByKey i "$1" | jq -r '.data[0][] | "\(.[2])|\(.[0])"')
}

component_active() {
    local path
    path="$(accel getComponent s "$1" | jq -r '.data[0]')"
    [[ "$(busctl --user call org.kde.kglobalaccel "$path" org.kde.kglobalaccel.Component isActive)" == "b true" ]]
}

key_state() {
    local target="$1" code="$2" held
    held="$(holder "$code")"
    if [[ -n "$held" ]]; then echo "held by $held"
    elif [[ ! -v known[$target] ]]; then echo "not registered"
    elif ! grep -qxF "$code" <<<"$(current_keys "$target")"; then echo "not set"
    elif ! component_active "${target%%|*}"; then echo "inactive until the next login"
    else echo active; fi
}

# Prints the keys that are not active, and counts them in $failed. With --check,
# keys that are only missing are no problem.
report() {
    local target code state active=0
    failed=0
    for target in "${targets[@]}"; do
        for code in ${wanted[$target]}; do
            state="$(key_state "$target" "$code")"
            if [[ "$state" == active ]]; then
                active=$((active + 1))
                continue
            fi
            warn "${names[$code]} -> $target: $state"
            [[ -n "$check" && "$state" == not\ * ]] || failed=$((failed + 1))
        done
    done
    info "$active shortcuts active"
}

load_known
if [[ -n "$check" ]]; then
    report
    exit $((failed > 0))
fi

held=""
for code in "${!owners[@]}"; do
    by="$(holder "$code")"
    [[ -z "$by" ]] || held+=$'\n'"  ${names[$code]} is held by $by"
done
[[ -z "$held" ]] || die "nothing changed; free these keys first:$held"

# Register and clear everything first, so keys can move between actions.
for target in "${targets[@]}"; do
    if [[ ! -v known[$target] ]]; then
        [[ -n "${wanted[$target]}" ]] || continue
        action_id "$target"
        accel doRegister as "${id[@]}" >/dev/null
    fi
    set_keys setForeignShortcutKeys 'asa(ai)' "$target" ""
done
for target in "${targets[@]}"; do
    [[ -n "${wanted[$target]}" ]] || continue
    set_keys setForeignShortcutKeys 'asa(ai)' "$target" "${wanted[$target]}"
    # Activate launchers now, not at the next login (SetPresent | NoAutoloading).
    if [[ "${target%%|*}" == *.desktop ]]; then
        set_keys setShortcutKeys 'asa(ai)u' "$target" "${wanted[$target]}" 6
    fi
done

sleep 0.5
load_known
report
for target in "${targets[@]}"; do
    if [[ -z "${wanted[$target]}" && -n "$(current_keys "$target")" ]]; then
        warn "not cleared: $target"
        failed=$((failed + 1))
    fi
done
exit $((failed > 0))
