#!/usr/bin/env bash
# Run from the Godot project directory after godot --headless --import.
set -eu
logs=${1:-$(mktemp -d)}
mkdir -p "$logs"
echo "Results: $logs"
for name in story_validation story_standalone story_quests story_sequence story_runtime story_edges story_regions story_save character_system character_matrix bridge_ritual exploration_director court_echo inner_bell temple_walk ambient_audio weather_system art_validation terraces valley_route story_walk one_night chapter_walk; do
    log="$logs/$name.log"
    args=(--script "tests/$name.gd")
    if [[ $name == chapter_walk ]]; then args=(--script tests/story_walk.gd -- chapter); fi
    if ! timeout 360 godot --headless --fixed-fps 60 "${args[@]}" >"$log" 2>&1 || grep -Eq 'SCRIPT ERROR|ERROR:' "$log"; then
        cat "$log"
        exit 1
    fi
    printf '%s  ' "$name"
    tail -1 "$log"
done
