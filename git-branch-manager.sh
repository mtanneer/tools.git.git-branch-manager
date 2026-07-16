#!/usr/bin/env bash
# Interactive htop-style git branch manager.
# bash 3.2 compatible (no assoc arrays, no mapfile) so it runs unmodified on mac and linux.

set -u

# ---- environment checks ----------------------------------------------------

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "Not inside a git repository." >&2
    exit 1
fi

if [ ! -t 0 ] || [ ! -t 1 ]; then
    echo "This tool requires an interactive terminal." >&2
    exit 1
fi

# ---- terminal setup / teardown ---------------------------------------------

cleanup() {
    tput cnorm 2>/dev/null
    tput rmcup 2>/dev/null
    stty sane 2>/dev/null
}
trap cleanup EXIT INT TERM

tput smcup 2>/dev/null
tput civis 2>/dev/null
stty -echo -icanon time 0 min 0 2>/dev/null

# ---- state ------------------------------------------------------------------

branches=()          # branch names, filtered view
all_branches=()       # unfiltered branch names
branch_meta=()        # parallel: "current|upstream|subject" per all_branches entry
selected=0
scroll_top=0
filter=""
status_msg=""

repo_name=$(basename "$(git rev-parse --show-toplevel)")

# ---- data loading -------------------------------------------------------------

load_branches() {
    all_branches=()
    branch_meta=()
    local line name current upstream subject
    while IFS= read -r line; do
        [ -z "$line" ] && continue
        name=$(printf '%s' "$line" | cut -d'|' -f1)
        current=$(printf '%s' "$line" | cut -d'|' -f2)
        upstream=$(printf '%s' "$line" | cut -d'|' -f3)
        subject=$(printf '%s' "$line" | cut -d'|' -f4-)
        all_branches+=("$name")
        branch_meta+=("${current}|${upstream}|${subject}")
    done < <(git for-each-ref --sort=-committerdate refs/heads/ \
        --format='%(refname:short)|%(HEAD)|%(upstream:short)|%(subject)')
    apply_filter
}

apply_filter() {
    branches=()
    local i name
    if [ -z "$filter" ]; then
        branches=("${all_branches[@]}")
    else
        for i in "${!all_branches[@]}"; do
            name="${all_branches[$i]}"
            case "$name" in
                *"$filter"*) branches+=("$name") ;;
            esac
        done
    fi
    local n=${#branches[@]}
    if [ "$n" -eq 0 ]; then
        selected=0
    elif [ "$selected" -ge "$n" ]; then
        selected=$((n - 1))
    fi
}

meta_for() {
    # echo metadata for branch name $1
    local i
    for i in "${!all_branches[@]}"; do
        if [ "${all_branches[$i]}" = "$1" ]; then
            printf '%s' "${branch_meta[$i]}"
            return
        fi
    done
}

# ---- rendering ----------------------------------------------------------------

COLOR_RESET=$'\033[0m'
COLOR_REVERSE=$'\033[7m'
COLOR_GREEN=$'\033[32m'
COLOR_DIM=$'\033[2m'
COLOR_RED=$'\033[31m'

render() {
    local rows cols
    rows=$(tput lines)
    cols=$(tput cols)

    tput cup 0 0
    tput ed

    printf '%s -- %d branch(es)%s\n' "$repo_name" "${#branches[@]}" \
        "$( [ -n "$filter" ] && printf ' [filter: %s]' "$filter" )"
    printf '%s\n' "----------------------------------------------------------------"

    local list_height=$((rows - 4))
    [ "$list_height" -lt 1 ] && list_height=1

    local n=${#branches[@]}
    if [ "$selected" -lt "$scroll_top" ]; then
        scroll_top=$selected
    fi
    if [ "$selected" -ge $((scroll_top + list_height)) ]; then
        scroll_top=$((selected - list_height + 1))
    fi
    [ "$scroll_top" -lt 0 ] && scroll_top=0

    local i end
    end=$((scroll_top + list_height))
    [ "$end" -gt "$n" ] && end=$n

    if [ "$n" -eq 0 ]; then
        printf '  (no branches match)\n'
    fi

    for ((i = scroll_top; i < end; i++)); do
        local name meta current upstream subject marker line_prefix
        name="${branches[$i]}"
        meta=$(meta_for "$name")
        current=$(printf '%s' "$meta" | cut -d'|' -f1)
        upstream=$(printf '%s' "$meta" | cut -d'|' -f2)
        subject=$(printf '%s' "$meta" | cut -d'|' -f3-)

        marker=" "
        [ "$current" = "*" ] && marker="*"

        local row_text
        row_text=$(printf '%s %-30s %-20s %s' "$marker" "$name" "$upstream" "$subject")
        row_text="${row_text:0:$((cols - 1))}"

        if [ "$i" -eq "$selected" ]; then
            printf '%s%s%s\n' "$COLOR_REVERSE" "$row_text" "$COLOR_RESET"
        elif [ "$current" = "*" ]; then
            printf '%s%s%s\n' "$COLOR_GREEN" "$row_text" "$COLOR_RESET"
        else
            printf '%s\n' "$row_text"
        fi
    done

    # pad remaining rows so footer stays pinned
    local printed=$((end - scroll_top))
    [ "$n" -eq 0 ] && printed=1
    for ((i = printed; i < list_height; i++)); do
        printf '\n'
    done

    tput cup $((rows - 2)) 0
    printf '%s' "${COLOR_DIM}"
    printf '%s' "up/down/j/k:move  enter:checkout  d:delete  D:force-delete  r:rename  /:filter  R:refresh  q:quit"
    printf '%s\n' "$COLOR_RESET"

    tput cup $((rows - 1)) 0
    tput el
    if [ -n "$status_msg" ]; then
        printf '%s' "$status_msg"
    fi
}

# ---- prompts --------------------------------------------------------------------

# read_line_raw: draw a prompt on the last row, read a line with basic backspace support.
# usage: read_line_raw "Prompt: "  -> result left in PROMPT_RESULT, return 1 if Esc-cancelled
read_line_raw() {
    local prompt="$1"
    local input=""
    local rows
    rows=$(tput lines)
    stty echo icanon 2>/dev/null
    tput cnorm 2>/dev/null

    local result=""
    local cancelled=1
    while true; do
        tput cup $((rows - 1)) 0
        tput el
        printf '%s%s' "$prompt" "$input"
        IFS= read -rsn1 ch
        case "$ch" in
            $'\x1b')
                cancelled=1
                break
                ;;
            $'\x7f'|$'\x08')
                input="${input%?}"
                ;;
            $'\n'|$'\r'|"")
                result="$input"
                cancelled=0
                break
                ;;
            *)
                input="${input}${ch}"
                ;;
        esac
    done
    stty -echo -icanon time 0 min 0 2>/dev/null
    tput civis 2>/dev/null
    PROMPT_RESULT="$result"
    return $cancelled
}

confirm() {
    local prompt="$1"
    local rows
    rows=$(tput lines)
    tput cup $((rows - 1)) 0
    tput el
    printf '%s%s (y/N): %s' "$COLOR_RED" "$prompt" "$COLOR_RESET"
    local ch
    IFS= read -rsn1 ch
    case "$ch" in
        y|Y) return 0 ;;
        *) return 1 ;;
    esac
}

# ---- actions ----------------------------------------------------------------

do_checkout() {
    local name="$1"
    cleanup
    if git checkout "$name" >/tmp/gbm_out.$$ 2>&1; then
        status_msg="Switched to '$name'"
    else
        status_msg="Checkout failed: $(tail -n1 /tmp/gbm_out.$$)"
    fi
    rm -f /tmp/gbm_out.$$
    tput smcup 2>/dev/null
    tput civis 2>/dev/null
    stty -echo -icanon time 0 min 0 2>/dev/null
}

do_delete() {
    local name="$1" force="$2"
    local meta current
    meta=$(meta_for "$name")
    current=$(printf '%s' "$meta" | cut -d'|' -f1)
    if [ "$current" = "*" ]; then
        status_msg="Cannot delete the currently checked-out branch"
        return
    fi

    local flag="-d"
    [ "$force" = "1" ] && flag="-D"

    local out
    if out=$(git branch "$flag" "$name" 2>&1); then
        status_msg="Deleted '$name'"
    else
        status_msg="Delete failed: $(printf '%s' "$out" | tail -n1)"
    fi
}

do_rename() {
    local name="$1"
    read_line_raw "New name for '$name': "
    if [ $? -ne 0 ] || [ -z "$PROMPT_RESULT" ]; then
        status_msg="Rename cancelled"
        return
    fi
    local out
    if out=$(git branch -m "$name" "$PROMPT_RESULT" 2>&1); then
        status_msg="Renamed '$name' -> '$PROMPT_RESULT'"
    else
        status_msg="Rename failed: $(printf '%s' "$out" | tail -n1)"
    fi
}

# ---- key handling -------------------------------------------------------------

read_key() {
    local first rc
    IFS= read -rsn1 first
    rc=$?
    if [ "$rc" -ne 0 ]; then
        printf 'TIMEOUT'
        return
    fi
    if [ -z "$first" ]; then
        # rc=0 with empty string: Enter was pressed (CR consumed by the terminal driver).
        printf 'ENTER'
        return
    fi
    if [ "$first" = $'\x1b' ]; then
        local second third
        # bash 3.2 (mac stock) only supports integer -t timeouts, so this waits
        # up to 1s to disambiguate a lone Esc from an arrow-key escape sequence.
        IFS= read -rsn1 -t 1 second
        if [ -z "$second" ]; then
            printf 'ESC'
            return
        fi
        IFS= read -rsn1 -t 1 third
        case "$second$third" in
            "[A") printf 'UP' ;;
            "[B") printf 'DOWN' ;;
            "[C") printf 'RIGHT' ;;
            "[D") printf 'LEFT' ;;
            *) printf 'ESC' ;;
        esac
        return
    fi
    case "$first" in
        $'\r'|$'\n')
            printf 'ENTER'
            return
            ;;
    esac
    printf '%s' "$first"
}

# ---- main loop -----------------------------------------------------------------

load_branches

while true; do
    render
    key=$(read_key)

    case "$key" in
        TIMEOUT)
            continue
            ;;
        UP|k)
            [ "$selected" -gt 0 ] && selected=$((selected - 1))
            status_msg=""
            ;;
        DOWN|j)
            [ $((selected + 1)) -lt "${#branches[@]}" ] && selected=$((selected + 1))
            status_msg=""
            ;;
        ENTER)
            if [ "${#branches[@]}" -gt 0 ]; then
                do_checkout "${branches[$selected]}"
                load_branches
            fi
            ;;
        d)
            if [ "${#branches[@]}" -gt 0 ]; then
                do_delete "${branches[$selected]}" 0
                load_branches
            fi
            ;;
        D)
            if [ "${#branches[@]}" -gt 0 ]; then
                if confirm "Force delete '${branches[$selected]}'?"; then
                    do_delete "${branches[$selected]}" 1
                    load_branches
                else
                    status_msg="Cancelled"
                fi
            fi
            ;;
        r)
            if [ "${#branches[@]}" -gt 0 ]; then
                do_rename "${branches[$selected]}"
                load_branches
            fi
            ;;
        /)
            read_line_raw "Filter: "
            if [ $? -eq 0 ]; then
                filter="$PROMPT_RESULT"
            fi
            apply_filter
            status_msg=""
            ;;
        R)
            load_branches
            status_msg="Refreshed"
            ;;
        q)
            break
            ;;
        *)
            ;;
    esac
done

exit 0
