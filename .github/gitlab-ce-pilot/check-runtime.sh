#!/usr/bin/env bash
set -euo pipefail

image=${1:?Pass the locally loaded candidate image}
revision=${2:?Pass the expected source commit}
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

container=$(docker run --detach --shm-size 256m \
  --publish 127.0.0.1::8080 \
  --env "GITLAB_OMNIBUS_CONFIG=$(cat "$script_dir/smoke-omnibus.rb")" \
  "$image")
trap 'docker rm --force --volumes "$container" >/dev/null' EXIT
endpoint=$(docker port "$container" 8080/tcp)

for attempt in $(seq 1 90); do
  if curl --silent --fail --max-time 5 \
    --header 'Host: gitlab-ce-smoke.invalid' "http://$endpoint/-/readiness" >/dev/null; then
    actual_revision=$(docker exec "$container" cat /opt/gitlab/embedded/service/gitlab-rails/REVISION)
    test "$actual_revision" = "$revision"
    docker exec "$container" grep --fixed-strings --quiet "bind 'tcp://127.0.0.1:8189'" \
      /var/opt/gitlab/gitlab-rails/etc/puma.rb
    docker exec "$container" grep --extended-regexp --quiet '^[[:space:]]*listen [^;]*:8080([[:space:]]|;)' \
      /var/opt/gitlab/nginx/conf/service_conf/gitlab-rails.conf
    echo 'GitLab candidate is ready through NGINX with a separate Puma listener.'
    exit 0
  fi

  if [[ "$(docker inspect --format '{{.State.Running}}' "$container")" != true ]]; then
    echo 'GitLab candidate stopped before reaching readiness.' >&2
    exit 1
  fi
  sleep 5
done

echo 'GitLab candidate readiness timed out.' >&2
exit 1
