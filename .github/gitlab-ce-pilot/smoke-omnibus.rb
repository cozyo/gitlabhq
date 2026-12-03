external_url 'http://gitlab-ce-smoke.invalid'

nginx['listen_port'] = 8080
nginx['listen_https'] = false
puma['port'] = 8189
puma['worker_processes'] = 2
sidekiq['concurrency'] = 5

prometheus_monitoring['enable'] = false
gitlab_kas['enable'] = false
registry['enable'] = false
