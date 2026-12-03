#!/usr/bin/env bash
set -euo pipefail

output=${1:?Pass the build-context directory}
revision=$(git rev-parse --verify 'HEAD^{commit}')

app_dir="$output/overlay/opt/gitlab/embedded/service/gitlab-rails"
source_files=(
  app/services/access_token_validation_service.rb
  lib/api/helpers/authentication.rb
  lib/api/metadata.rb
  lib/gitlab/api_authentication/token_resolver.rb
  lib/gitlab/auth.rb
  lib/gitlab/auth/auth_finders.rb
  lib/gitlab/auth/console_token_source.rb
)

for source_file in "${source_files[@]}"; do
  install -d -m 0755 "$app_dir/${source_file%/*}"
  git show "$revision:$source_file" > "$app_dir/$source_file"
  chmod 0644 "$app_dir/$source_file"
done

printf '%s\n' "$revision" > "$app_dir/REVISION"
chmod 0644 "$app_dir/REVISION"
git show "$revision:.github/gitlab-ce-pilot/Dockerfile" > "$output/Dockerfile"
