GIT_NAME = Qingshan
GIT_MAIL = qs@qingshan.dev

OS := $(shell uname -s | tr A-Z a-z)

# Tools installed by an earlier recipe (brew, mise and its shims) must be found
# by later ones in the same run. macOS ships make 3.81, which looks commands up
# in its own PATH unless recipes go through a shell it does not recognize.
SHELL := /usr/bin/env bash
export PATH := $(HOME)/.local/share/mise/shims:$(HOME)/.local/bin:/opt/homebrew/bin:/usr/local/bin:$(PATH)

.PHONY: install
install: setup tools

.PHONY: doctor
doctor:
	@./bin/dotfiles-doctor

.PHONY: dotfiles-bootstrap
dotfiles-bootstrap:
	@mkdir -p ${HOME}/.config/mise
	@ln -snf ${HOME}/.dotfiles/mise/config.toml ${HOME}/.config/mise/config.toml

.PHONY: bootstrap
bootstrap: mise-tools
	mise dotfiles apply --yes ${HOME}/.config/mise/config.toml

.PHONY: mise-tools
mise-tools: dotfiles-bootstrap
	mise install

.PHONY: setup
setup: setup-$(OS) bootstrap
	touch ~/.hushlogin

.PHONY: setup-darwin
setup-darwin:
	bash ./macos/bootstrap.sh

.PHONY: setup-linux
setup-linux:
	@if [ -f /etc/redhat-release ]; then bash ./linux/redhat/setup.sh; fi
	@if [ -f /etc/debian_version ]; then bash ./linux/debian/setup.sh; fi
	@if command -v omarchy >/dev/null 2>&1; then bash ./linux/omarchy/setup.sh; fi

.PHONY: tools
tools: shells tmux rex git vim dirs

# Distros create default shell files, which mise refuses to overwrite.
.PHONY: backup-shells
backup-shells:
	@for f in .profile .bashrc .bash_profile .zshrc .zprofile; do \
		if [ -f "$(HOME)/$$f" ] && [ ! -L "$(HOME)/$$f" ]; then \
			mv -v "$(HOME)/$$f" "$(HOME)/$$f.$$(date +%Y%m%d%H%M%S).bak" || exit 1; \
		fi; \
	done

.PHONY: shells
shells: dotfiles-bootstrap backup-shells
	mise dotfiles apply --yes \
		${HOME}/.profile \
		${HOME}/.bashrc ${HOME}/.bash_profile \
		${HOME}/.zshrc ${HOME}/.zprofile \
		${HOME}/.config/fish/config.fish ${HOME}/.config/lsd/config.yml ${HOME}/.config/starship.toml

.PHONY: tmux
tmux: dotfiles-bootstrap
	mise dotfiles apply --yes ${HOME}/.config/tmux/tmux.conf

.PHONY: rex
rex: dotfiles-bootstrap
	mise dotfiles apply --yes ${HOME}/.config/rex/init.lua
	@if command -v rex >/dev/null 2>&1; then \
		rex config reload || echo "rex: config not reloaded (is Rex running?)" >&2; \
	fi

# Keep an existing identity: ~/.gitconfig may link to the private local/ one.
.PHONY: git
git:
	@git config --global user.name >/dev/null || git config --global user.name $(GIT_NAME)
	@git config --global user.email >/dev/null || git config --global user.email $(GIT_MAIL)
	git config --global push.default current

.PHONY: vim
vim: dotfiles-bootstrap
	mise dotfiles apply --yes ${HOME}/.vimrc
	curl -fLo ~/.vim/autoload/plug.vim --create-dirs https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
	vim +PlugInstall +qall
	@if command -v nvim >/dev/null 2>&1; then nvim --headless "+Lazy! update" +qa; fi

.PHONY: dirs
dirs:
	@test -d ~/.bin || mkdir -v ~/.bin
	@test -d ~/code || mkdir -v ~/code
	@test -d ~/work || mkdir -v ~/work

.PHONY: tailscale
tailscale: tailscale-$(OS)
	sudo tailscale up

.PHONY: tailscale-darwin
tailscale-darwin:
	brew install tailscale
	sudo brew services start tailscale

.PHONY: tailscale-linux
tailscale-linux:
	curl -fsSL https://tailscale.com/install.sh | sh
	sudo systemctl enable --now tailscaled

.PHONY: desktop
desktop: desktop-$(OS)

.PHONY: terminal
terminal: alacritty ghostty rex

.PHONY: alacritty
alacritty: dotfiles-bootstrap
	mise dotfiles apply --yes ${HOME}/.config/alacritty/alacritty.toml

.PHONY: ghostty
ghostty: dotfiles-bootstrap
	mise dotfiles apply --yes ${HOME}/.config/ghostty/config.ghostty

.PHONY: editor
editor: ideavim

.PHONY: ideavim
ideavim: dotfiles-bootstrap
	mise dotfiles apply --yes ${HOME}/.config/ideavim/ideavimrc

.PHONY: skhd
skhd: dotfiles-bootstrap
	mise dotfiles apply --yes ${HOME}/.config/skhd/skhdrc
	brew install asmvik/formulae/skhd
	skhd --start-service

.PHONY: desktop-darwin
desktop-darwin: terminal editor skhd
	@bash ./macos/setup.sh

.PHONY: desktop-linux
desktop-linux: terminal editor
	@if command -v omarchy >/dev/null 2>&1; then bash ./omarchy/setup.sh; fi

.PHONY: lint
lint:
	shellcheck -S warning $$(git grep -lE '^#!.*[/ ](ba)?sh$$')
	@if command -v fish >/dev/null 2>&1; then fish --no-execute fish/config.fish; fi

.PHONY: test
test: server-test desktop-test

.PHONY: server-test
server-test:
	make -C ./deploy/devpod server-test

.PHONY: desktop-test
desktop-test:
	make -C ./deploy/devpod desktop-test

.DEFAULT_GOAL := install
