# afirth's dotfiles

Modified from geerlinguy. This stuff is just here for me to set up my boxes. If you find it useful, fork away.

## quickstart

# Ubuntu 22.04
```
sudo apt-get update
sudo apt-get install -y git make software-properties-common
sudo add-apt-repository --yes ppa:apt-fast/stable
sudo apt-get update
sudo apt-get install -y apt-fast
mkdir ~/git
cd ~/git && git clone https://github.com/afirth/dotfiles
cd dotfiles
make
```

# OSX
```
cd mac-dev-playbook && ansible-playbook main.yml -i inventory -K --tags "dotfiles"
```

## Makefile development

Package recipes call `apt-fast` directly. Install it before running Make.
Override `apt` to use another package manager, for example
`make apt="sudo apt-get"`.
Installations run serially even with `make -j`, because APT and asdf share mutable
state. The default setup sets Zsh as your login shell. Run `make login-shell`
to apply the shell setup on its own, then log out and back in.

Run the Makefile regression checks without installing packages or changing your
home directory:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -v
```

These checks execute Make and Bash with stubbed package managers, network clients
and desktop commands. They cover dependency ordering, repeat runs and failures;
a full desktop installation still needs validation on Ubuntu 22.04.

## Dotfiles

`make dotfiles` symlinks every path in the Makefile's `dotfiles` list from this
checkout into `$HOME` at the same relative path. To track a new config file,
move it into the repo at its `$HOME`-relative path, add it to that list, and run
`make dotfiles`. Keep secrets and machine-specific credentials out of the repo.

### Claude Code

`.claude/settings.json` and `.claude/statusline-command.sh` are linked into
`~/.claude/`. The status line mirrors the `afirth` zsh theme (cwd, git branch,
dirty marker) and appends the model and context usage; it needs `jq`, which
`make apt-utils` installs. Settings changed from inside Claude Code (for example
`/config` or `/plugin`) are written through the symlink into this repo, so
review and commit them like any other change.

## Ubuntu hibernation

On Ubuntu 24.04 with an ext4 root filesystem and GRUB, run this from the
dotfiles checkout:

```sh
sudo ./enable-hibernation.sh
```

The script adds a 20 GiB swap file at `/swap-hibernate.img` alongside existing
swap and configures GRUB to resume from it. The swap file is on the root
filesystem, so it shares that filesystem's encryption.

Reboot into Ubuntu to load the resume settings. Save your work, run
`sudo systemctl hibernate`, then power the machine back on and confirm that
your session is restored.

## Description

My configuration. OSX centric

[edit 2019 - not anymore! I've joined #linuxmasterrace on most of my boxes]

## License

MIT / BSD

## Cloudflare WARP

Install the Linux client separately from the default desktop setup:

```sh
make cloudflare-warp
```

This opt-in target uses Cloudflare's [official APT repository](https://pkg.cloudflareclient.com/)
for the machine's Ubuntu or Debian codename and amd64/arm64 architecture. Ubuntu
22.04 uses `jammy`. The release must be available in Cloudflare's repository.
The target installs the repository signing key with a scoped `signed-by` keyring,
then installs `cloudflare-warp`. An installed package is left unchanged on repeat
runs. Package operations use the Makefile’s `apt` setting by default and
can be overridden with `warp-apt`.

Registration and connection are explicit steps, following Cloudflare's
[Linux client instructions](https://developers.cloudflare.com/warp-client/get-started/linux/):

```sh
warp-cli registration new
warp-cli connect
warp-cli status
curl https://www.cloudflare.com/cdn-cgi/trace  # expect warp=on
```

The Make target does not register an account, accept terms on your behalf, or
connect the tunnel. Use `warp-cli disconnect` to disconnect.

Run the installation orchestration tests without root, network access, or a
running WARP service (requires Python 3, GNU Make, Bash and GnuPG):

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -v
```
