#!/usr/bin/env bash
set -euo pipefail

output=${1:?Pass the build-context directory}
revision=$(git rev-parse --verify 'HEAD^{commit}')

source_file=lib/api/metadata.rb
app_dir="$output/overlay/opt/gitlab/embedded/service/gitlab-rails"
install -d -m 0755 "$app_dir/lib/api"
git show "$revision:$source_file" > "$app_dir/$source_file"
printf '%s\n' "$revision" > "$app_dir/REVISION"
chmod 0644 "$app_dir/$source_file" "$app_dir/REVISION"
git show "$revision:.github/gitlab-ce-pilot/Dockerfile" > "$output/Dockerfile"
