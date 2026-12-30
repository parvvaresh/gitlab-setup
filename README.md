# GitLab CE + Runner with Ansible

Ansible playbook that installs **GitLab Community Edition** and, optionally, **GitLab Runner**
on Ubuntu 22.04, 24.04 or 26.04. It supports IP-only and domain setups, with HTTPS via Let's Encrypt.

## Requirements

- On your machine: `ansible-core` 2.16+ (no extra collections needed)
- On the servers: Ubuntu, SSH access as root or a sudo user, and at least 8 GB RAM for GitLab
- Optional: a domain pointing to the server IP

## Quick start

```bash
cp inventory.example.yml inventory.yml   # fill in IPs, domain, etc.
ansible all -m ping
ansible-playbook site.yml
```

With a sudo user that needs a password, add `--ask-become-pass`.
The playbook can be re-run safely; it only changes what differs.

Run one part only:

```bash
ansible-playbook site.yml --tags gitlab
ansible-playbook site.yml --tags runner
```

## Settings

Set these in `inventory.yml`. The full list is in `roles/*/defaults/main.yml`.

| Variable | Default | Description |
|---|---|---|
| `gitlab_server_ip` | – | Public IPv4 of the GitLab server (required) |
| `gitlab_domain` | empty | Real domain; empty = IP / local hostname mode |
| `gitlab_letsencrypt` | `true` | HTTPS via Let's Encrypt (domain mode only) |
| `gitlab_letsencrypt_email` | empty | Required when Let's Encrypt is used |
| `gitlab_local_hostname` | `gitlab.local` | Hostname when there is no domain |
| `gitlab_access_via` | `ip` | `ip` or `hostname` (no-domain mode) |
| `gitlab_external_url` | computed | Override the URL |
| `gitlab_version` | empty | Pin a version, e.g. `19.7.0-ce.0` |
| `gitlab_apt_upgrade` | `false` | Upgrade all system packages first |
| `gitlab_extra_config` | empty | Extra lines for `gitlab.rb` |
| `gitlab_create_backup` | `true` | Create a backup if none exists |
| `gitlab_show_root_password` | `false` | Print the initial root password |

## GitLab Runner

Add hosts to the `gitlab_runners` group: the GitLab server itself, other machines, or both.

| Variable | Default | Description |
|---|---|---|
| `gitlab_runner_token` | empty | `glrt-...` token; empty = create an instance runner automatically |
| `gitlab_runner_url` | GitLab URL | Set it when GitLab is not managed by this playbook |
| `gitlab_runner_executor` | `docker` | `docker` or `shell` |
| `gitlab_runner_docker_image` | `alpine:latest` | Default job image |
| `gitlab_runner_docker_privileged` | `false` | Needed for docker-in-docker |
| `gitlab_runner_docker_extra_hosts` | computed | List of `host:ip` for job containers |
| `gitlab_runner_tags` | `[]` | Tags for auto-created runners |
| `gitlab_runner_run_untagged` | `true` | Run untagged jobs (auto-created runners) |
| `gitlab_runner_concurrent` | `2` | Parallel jobs per machine |

Runner settings other than `gitlab_runner_concurrent` apply at registration. To change them later, edit
`/etc/gitlab-runner/config.toml`, or run `gitlab-runner unregister --name <name>` and re-run the playbook.

Encrypt a token instead of storing it as plain text:

```bash
ansible-vault encrypt_string --stdin-name gitlab_runner_token   # paste the output into inventory.yml
ansible-playbook site.yml --ask-vault-pass
```

## Login

The user is `root`. Read the initial password on the server (GitLab deletes the file after 24 hours):

```bash
sudo cat /etc/gitlab/initial_root_password
```

If it is gone: `sudo gitlab-rake "gitlab:password:reset[root]"`.

## Common tasks

- **Switch to a domain with HTTPS:** set `gitlab_domain` and `gitlab_letsencrypt_email`, then re-run the
  playbook. Runners that are already registered keep the old URL and must be registered again.
- **Upgrade GitLab:** back up, set `gitlab_version`, and re-run. Do not skip the required stops in the
  [upgrade path](https://docs.gitlab.com/update/upgrade_paths/).
- **Back up:** `sudo gitlab-backup create` writes to `/var/opt/gitlab/backups/`. It does not include
  `/etc/gitlab/gitlab-secrets.json` and `gitlab.rb`; copy those separately, or the backup cannot be fully restored.

## Migrating from the old shell scripts

`install_gitlab.sh`, `install_gitlab_runner.sh` and `.env` are replaced by this playbook. Move your `.env`
values to `inventory.yml`. To avoid registering an existing runner twice, set `gitlab_runner_name` to its
current name. Legacy registration tokens are no longer supported; use a `glrt-...` token.
