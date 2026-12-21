{{- /* Put proto's shims and Homebrew on PATH, since chezmoi scripts do not load the shell config. */ -}}
export PROTO_HOME="{{ .chezmoi.homeDir }}/.proto"
export PATH="${PROTO_HOME}/shims:${PROTO_HOME}/bin:{{ if eq .chezmoi.os "darwin" }}/opt/homebrew/bin:{{ end }}${PATH}"