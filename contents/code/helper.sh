#!/usr/bin/env bash
set -euo pipefail

# Helper script for the Dell Monitor Control Plasma 6 widget.
# Subcommands:
#   detect
#       -> TSV lines: <id>\t<model>\t<brightness>\t<contrast>\t<input_hex>\t<inputs_spec>
#       where <inputs_spec> is comma-separated "hex:Label" pairs (from cached ddcutil capabilities)
#   set <id> <brightness|-> <contrast|-> [input_hex|-]
#       -> updates VCP 10 (brightness), 12 (contrast), and/or 60 (input source)
#   clear-cache
#       -> clears cached monitor capability files

cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/dell-monitor-control"
mkdir -p "$cache_dir"

get_inputs_spec() {
    local id="$1"
    local model="$2"
    local safe_key
    safe_key="$(printf '%s' "$model" | tr -cs 'A-Za-z0-9._-' '_')"
    local cache_file="$cache_dir/inputs_${id}_${safe_key}.txt"

    if [[ -s "$cache_file" ]]; then
        cat "$cache_file"
        return 0
    fi

    local caps spec
    caps="$(ddcutil --sleep-multiplier .5 -d "$id" capabilities 2>/dev/null || true)"
    spec="$(awk '
        /Feature:[[:space:]]*60[[:space:]]/ { in60=1; next }
        in60 && /Feature:/ { in60=0 }
        in60 && /Values:/ { invals=1; next }
        in60 && invals && /^[[:space:]]*[0-9a-fA-F]+:[[:space:]]*/ {
            line=$0
            sub(/^[[:space:]]*/, "", line)
            code=tolower(substr(line, 1, index(line, ":") - 1))
            label=substr(line, index(line, ":") + 1)
            sub(/^[[:space:]]*/, "", label)
            sub(/[[:space:]]*$/, "", label)
            gsub(/[,	]/, " ", label)
            if (out != "") out = out ","
            out = out code ":" label
        }
        END { print out }
    ' <<< "$caps")"

    if [[ -n "$spec" ]]; then
        printf '%s' "$spec" > "$cache_file"
    fi
    printf '%s' "$spec"
}

cmd="${1:-detect}"

case "$cmd" in
    detect)
        output="$(ddcutil detect 2>/dev/null || true)"
        current_id=""
        current_model=""

        emit_display() {
            local id="$1"
            local model="$2"
            [[ -z "$id" ]] && return 0
            [[ -z "$model" ]] && model="Display $id"

            local vcp b c inp inputs_spec
            vcp="$(ddcutil --sleep-multiplier .5 -d "$id" getvcp 10 12 60 --brief 2>/dev/null || true)"
            b="$(awk '/^VCP 10 C / { print $4 }' <<< "$vcp")"
            c="$(awk '/^VCP 12 C / { print $4 }' <<< "$vcp")"
            inp="$(awk '/^VCP 60 / { val=$NF; sub(/^x/, "", val); print tolower(val) }' <<< "$vcp")"
            b="${b:-50}"
            c="${c:-50}"
            inputs_spec="$(get_inputs_spec "$id" "$model")"
            printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$id" "$model" "$b" "$c" "$inp" "$inputs_spec"
        }

        while IFS= read -r line; do
            if [[ "$line" =~ ^Display[[:space:]]+([0-9]+)$ ]]; then
                emit_display "$current_id" "$current_model"
                current_id="${BASH_REMATCH[1]}"
                current_model=""
            elif [[ -n "$current_id" && "$line" =~ ^[[:space:]]*Model:[[:space:]]*(.+)$ ]]; then
                current_model="${BASH_REMATCH[1]}"
            fi
        done <<< "$output"
        emit_display "$current_id" "$current_model"
        ;;

    set)
        display_id="${2:-}"
        brightness="${3:--}"
        contrast="${4:--}"
        input_hex="${5:--}"

        if [[ -z "$display_id" ]]; then
            echo "Missing display id" >&2
            exit 1
        fi

        args=()
        if [[ "$brightness" != "-" ]]; then
            if ! [[ "$brightness" =~ ^[0-9]+$ ]] || (( brightness < 0 || brightness > 100 )); then
                echo "Invalid brightness: $brightness" >&2
                exit 1
            fi
            args+=(10 "$brightness")
        fi
        if [[ "$contrast" != "-" ]]; then
            if ! [[ "$contrast" =~ ^[0-9]+$ ]] || (( contrast < 0 || contrast > 100 )); then
                echo "Invalid contrast: $contrast" >&2
                exit 1
            fi
            args+=(12 "$contrast")
        fi
        if [[ "$input_hex" != "-" && -n "$input_hex" ]]; then
            clean_hex="${input_hex#0x}"
            clean_hex="${clean_hex#x}"
            if ! [[ "$clean_hex" =~ ^[0-9a-fA-F]{1,2}$ ]]; then
                echo "Invalid input source: $input_hex" >&2
                exit 1
            fi
            args+=(60 "0x$clean_hex")
        fi

        if (( ${#args[@]} == 0 )); then
            echo "No values specified" >&2
            exit 1
        fi

        ddcutil --sleep-multiplier .5 -d "$display_id" setvcp "${args[@]}"
        ;;

    clear-cache)
        rm -f "$cache_dir"/inputs_*.txt
        echo "Cache cleared"
        ;;

    *)
        echo "Usage: $0 {detect|set <id> <brightness|-> <contrast|-> [input_hex|-]|clear-cache}" >&2
        exit 1
        ;;
esac
