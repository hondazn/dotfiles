set -l os (uname -s)

# opencode / pnpm
fish_add_path --global --path "$HOME/.opencode/bin"
if not set -q PNPM_HOME; or test -z "$PNPM_HOME"
	switch $os
		case Darwin
			set -gx PNPM_HOME "$HOME/Library/pnpm"
		case '*'
			if set -q XDG_DATA_HOME; and test -n "$XDG_DATA_HOME"
				set -gx PNPM_HOME "$XDG_DATA_HOME/pnpm"
			else
				set -gx PNPM_HOME "$HOME/.local/share/pnpm"
			end
	end
end
fish_add_path --global --path "$PNPM_HOME/bin" "$PNPM_HOME"

# 環境変数は非対話でも設定する。fish はログインシェルなので、
# rex run が起動するコマンドもここで PATH を得る。
if test -x /opt/homebrew/bin/brew
	eval "$(/opt/homebrew/bin/brew shellenv)"
else if test -x /usr/local/bin/brew
	eval "$(/usr/local/bin/brew shellenv)"
else if test -x /home/linuxbrew/.linuxbrew/bin/brew
	eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
end
if test -f "$HOME/.cargo/env.fish"
	source "$HOME/.cargo/env.fish"
end
fish_add_path --global --path "$HOME/bin" "$HOME/.local/bin" "$HOME/.bun/bin"
# moonbit
fish_add_path --global --path "$HOME/.moon/bin"
set -gx XDG_CONFIG_HOME "$HOME/.config"
# Cursor CLI: XDG_CONFIG_HOME があると設定が ~/.config/cursor に逸れる。
# agents/skills は常に ~/.cursor なので、設定もここに揃える。
set -gx CURSOR_CONFIG_DIR "$HOME/.cursor"
set -gx EDITOR nvim
set -gx CLAUDE_CODE_DISABLE_ADAPTIVE_THINKING 1
if not status is-interactive; and command -q mise
	mise activate fish --shims | source
end

if status is-interactive
	if command -q tabs; and isatty stdout; and set -q TERM; and test "$TERM" != dumb
		tabs -4
	end

	if command -q mise
		mise activate fish | source
	end
	if command -q sk
		sk --shell fish | source
	end
	if command -q moon
		moon shell-completion --shell fish | source
	end

	# Alias
	if command -q eza
		alias ll "eza -la --color=always --group-directories-first --icons --hyperlink"
		alias la "eza -a --color=always --group-directories-first --icons --hyperlink"
	end
	# herdr の open-in-nvim plugin が #<line> を読んで該当行へ飛ぶ。
	alias rg "rg --hyperlink-format=kitty"
	alias gst "git status --short --branch"
	alias glog "git log --oneline --decorate=short --date=format:'%Y-%m-%d %H:%M:%S' --pretty=format:'%Cgreen%h %C(yellow)%cd %Cred%d %Creset%s %Cblue<%cn>'"
	alias ggra "git log --graph --oneline --decorate=short --date=format:'%Y-%m-%d %H:%M:%S' --pretty=format:'%Cgreen%h %C(yellow)%cd %Cred%d %Creset%s %Cblue<%cn>'"
	alias gdifff "git diff --name-only"
	alias gdiffw "git diff --word-diff"

	if test "$os" = Darwin; and command -q afplay
		alias beep "afplay /System/Library/Sounds/Blow.aiff"
	end

	# key bindings
	bind \cq 'gwcd; commandline -f repaint'
end
# >>> kache test runner >>>
if test -z "$CARGO_TARGET_AARCH64_APPLE_DARWIN_RUNNER"; set -gx CARGO_TARGET_AARCH64_APPLE_DARWIN_RUNNER 'kache test-runner'; else; set -gx CARGO_TARGET_AARCH64_APPLE_DARWIN_RUNNER $CARGO_TARGET_AARCH64_APPLE_DARWIN_RUNNER; end
# <<< kache test runner <<<
# >>> kache compiler cache >>>
if test "$PATH[1]" != '/Users/hondazn/.local/lib/kache/shims'
    set -gx PATH '/Users/hondazn/.local/lib/kache/shims' $PATH
end
# <<< kache compiler cache <<<
