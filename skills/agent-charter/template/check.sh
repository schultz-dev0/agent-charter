#!/usr/bin/env bash
# check.sh [--brief] [agents-dir]
#
# Full mode prints the live state of the agents folder and exits 1 when something needs cleaning, so it can
# run in a test script or a pre-commit hook.
#
# --brief prints the short session-start summary and always exits 0. It is built to run as a global
# SessionStart hook: in a project with no agents folder it prints nothing.
#
# Ages come from the date in the file name, not mtime: a clone or pull resets mtime on every file.
set -euo pipefail
shopt -s nullglob

MEMORY_CAP=${MEMORY_CAP:-80}
DECISIONS_CAP=${DECISIONS_CAP:-40}
SESSION_CAP=${SESSION_CAP:-60}
STALE_DAYS=${STALE_DAYS:-3}
INBOX_DAYS=${INBOX_DAYS:-7}
PREFILL_CAP=${PREFILL_CAP:-12000}
# Paths relative to the agents folder, for projects with their own layout.
MEMORIES=${MEMORIES:-memories}
MAP=${MAP:-MAP.md}
DECISIONS=${DECISIONS:-memories/decisions.md}
BRIEF_INBOX_LINES=10

mode=full
if [ "${1:-}" = --brief ]; then
    mode=brief
    shift
fi

# The agents folder: the argument, else docs/agents in the current git repo (the global hook),
# else the folder this script sits in (a copy vendored somewhere other than docs/agents).
script_dir=$(cd "$(dirname "$0")" && pwd)
repo_root=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
if [ -n "${1:-}" ]; then
    agents_dir=$1
elif [ -d "$repo_root/docs/agents/sessions" ]; then
    agents_dir=$repo_root/docs/agents
else
    agents_dir=$script_dir
fi
if [ ! -d "$agents_dir/sessions" ]; then
    exit 0
fi
cd "$agents_dir"
repo_root=$(git rev-parse --show-toplevel 2>/dev/null || (cd ../.. && pwd))

# GNU date first, then BSD/macOS.
days_ago() {
    date -d "-$1 days" +%F 2>/dev/null || date -v-"$1"d +%F
}

field() {
    sed -n "s/^$1: *//p" "$2" | head -n 1
}

file_date() {
    basename "$1" | grep -oE '^[0-9]{4}-[0-9]{2}-[0-9]{2}' || true
}

print_active_claims() {
    for note in sessions/*.md; do
        case "$(field status "$note")" in
            active | in-progress)
                echo "  $note  $(field claim "$note")"
                ;;
        esac
    done
}

count_paused() {
    grep -l '^status: *paused' sessions/*.md 2>/dev/null | wc -l | tr -d ' '
}

brief() {
    echo "Agent charter: $agents_dir (rules: Charter.md)"

    local name email person
    name=$(git config user.name || true)
    email=$(git config user.email || true)
    echo "Git user: $name <$email>"
    if [ -f "$MEMORIES/people.md" ] && [ -n "$name" ]; then
        person=$(grep -F -- "$name" "$MEMORIES/people.md" | head -n 1 || true)
        echo "  people.md: ${person:-no match; ask the human who they are}"
    fi

    echo "Active claims (do not touch these paths):"
    print_active_claims
    echo "Paused: $(count_paused) (check.sh lists them)"

    local inbox=(inbox/*.md)
    echo "Inbox: ${#inbox[@]} notes"
    if [ "${#inbox[@]}" -gt 0 ]; then
        printf '  %s\n' "${inbox[@]:0:$BRIEF_INBOX_LINES}"
    fi

    if [ -f "$MAP" ]; then
        echo "Memory map (read one when the task needs it):"
        grep '^- ' "$MAP" | sed 's/^/  /'
    fi
    if [ -f "$DECISIONS" ]; then
        echo "Before proposing where code goes or how a part is built, read the rulings in $DECISIONS."
    fi
    echo "Past work: grep -ril <term> $agents_dir/sessions"
}

if [ "$mode" = brief ]; then
    brief
    problems=$("$0" "$agents_dir" 2>/dev/null | grep -c '^  !' || true)
    if [ "$problems" -gt 0 ]; then
        echo "check.sh found $problems problems: run it and sweep what is clearly dead."
    fi
    exit 0
fi

problems=0
flag() {
    echo "  ! $*"
    problems=1
}

stale_cutoff=$(days_ago "$STALE_DAYS")
inbox_cutoff=$(days_ago "$INBOX_DAYS")

echo "Active claims:"
print_active_claims
for note in sessions/*.md; do
    started=$(file_date "$note")
    status=$(field status "$note")
    if [ -z "$started" ]; then
        flag "$note: name must start with YYYY-MM-DD"
        continue
    fi
    if [ -z "$status" ]; then
        flag "$note: no status line"
        continue
    fi
    if [[ "$status" =~ ^(active|in-progress)$ ]] && [[ "$started" < "$stale_cutoff" ]]; then
        flag "$note: active since $started; still working? if not, sweep it (Charter.md)"
    fi
done

echo "Paused:"
for note in sessions/*.md; do
    if [ "$(field status "$note")" = paused ]; then
        echo "  $note  next: $(field next "$note")"
    fi
done

echo "Inbox:"
for note in inbox/*.md; do
    sent=$(file_date "$note")
    echo "  $note"
    if [ -z "$sent" ] || [[ "$sent" < "$inbox_cutoff" ]]; then
        flag "$note: older than $INBOX_DAYS days; act on it and delete it, or move it to a memory"
    fi
done

echo "Size:"
for file in "$MEMORIES"/*.md; do
    cap=$MEMORY_CAP
    if [ "$file" = "$DECISIONS" ]; then
        cap=$DECISIONS_CAP
    fi
    lines=$(wc -l < "$file")
    if [ "$lines" -gt "$cap" ]; then
        flag "$file: $lines lines, cap $cap"
    fi
done
for note in sessions/*.md; do
    lines=$(wc -l < "$note")
    if [ "$(field status "$note")" != done ] && [ "$lines" -gt "$SESSION_CAP" ]; then
        flag "$note: $lines lines, cap $SESSION_CAP"
    fi
done

# What a new session pays before its first prompt: the instruction files that load by themselves plus the brief.
prefill=$(brief | wc -c)
for file in "$repo_root/AGENTS.md" "$repo_root/CLAUDE.md"; do
    if [ -f "$file" ]; then
        prefill=$((prefill + $(wc -c < "$file")))
    fi
done
echo "  prefill: $prefill bytes (cap $PREFILL_CAP)"
if [ "$prefill" -gt "$PREFILL_CAP" ]; then
    flag "prefill over cap: shrink AGENTS.md or move rules into the folders they govern"
fi

# Windows PowerShell 5 writes UTF-16 with >> and Out-File. Git then treats the file as binary:
# no diffs, no merges, and a conflict keeps one side whole.
echo "Encoding:"
while IFS= read -r file; do
    if ! iconv -f UTF-8 -t UTF-8 "$file" > /dev/null 2>&1; then
        flag "$file: not UTF-8"
    fi
done < <(find . -name '*.md' | sed 's|^\./||'; if [ -f "$DECISIONS" ]; then echo "$DECISIONS"; fi) | sort -u

exit "$problems"
