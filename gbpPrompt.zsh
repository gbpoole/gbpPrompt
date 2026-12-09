# gbpPrompt
# https://github.com/gbpoole/gbpPrompt
# MIT License
#
# Pure (https://github.com/sindresorhus/pure) with gbpPrompt's look.
# pure.zsh and async.zsh are Pure's own files, unchanged, so Pure's fixes
# merge in from upstream; everything gbpPrompt adds is in this file:
#
# - the preprompt's segments, in this order: the path; user@host (over SSH,
#   in a container, or as root); git: an icon and the branch, then the dirty
#   marker and the arrows; the pyenv version; the conda env; the run time
# - the pyenv version, found the way pyenv finds it but without running
#   pyenv, and coloured differently when it comes from the global version
#   file
# - its colours and arrows, and a symbol before the prompt symbol
#   (GBPPROMPT_PROMPT_PRESYMBOL)
#
# Pure's options (the PURE_* variables and zstyle :prompt:pure:...) all
# apply, colours included, e.g. zstyle :prompt:pure:pyenv:global color red.

# This file's directory, which holds Pure's files (when sourced, or
# autoloaded as prompt_gbpPrompt_setup).  It's kept in an associative array
# because a scalar holding a directory would name it for %~ (AUTO_NAME_DIRS).
typeset -gA prompt_gbpPrompt_state
prompt_gbpPrompt_state[dir]=${${(%):-%x}:A:h}

# Set psvar[24] to the pyenv version, as 'pyenv version-name' names it, and
# prompt_gbpPrompt_pyenv_color to the colour for where it came from: the
# PYENV_VERSION variable or the nearest .python-version (pyenv), or the
# global version file (pyenv:global).  Empty where pyenv isn't in use.
prompt_gbpPrompt_pyenv() {
	setopt localoptions noshwordsplit
	psvar[24]=
	(( $+functions[pyenv] || $+commands[pyenv] )) || return

	typeset -g prompt_gbpPrompt_pyenv_color=pyenv
	local version=$PYENV_VERSION file= dir line
	local -a versions words
	if [[ -z $version ]]; then
		# The nearest .python-version above PYENV_DIR, then above PWD
		for dir in ${PYENV_DIR:-$PWD} $PWD; do
			while :; do
				if [[ -f $dir/.python-version ]]; then
					file=$dir/.python-version
					break 2
				fi
				[[ -n $dir ]] || break
				dir=${dir%/*}
			done
		done
		if [[ -z $file ]]; then
			file=${PYENV_ROOT:-$HOME/.pyenv}/version
			prompt_gbpPrompt_pyenv_color=pyenv:global
		fi
		# The first word of each line, skipping blank lines and comments
		if [[ -r $file ]]; then
			for line in ${(f)"$(<$file)"}; do
				words=(${=line//$'\r'/ })
				[[ -n $words[1] && $words[1] != \#* ]] && versions+=($words[1])
			done
		fi
		version=${(j.:.)versions}
	fi
	versions=(${(s.:.)version})
	psvar[24]=${(j.:.)versions#python-}
	[[ -n $psvar[24] ]] || psvar[24]=system
}

prompt_gbpPrompt_precmd() {
	prompt_gbpPrompt_pyenv
	psvar[25]=${CONDA_DEFAULT_ENV//[$'\t\r\n']}
}

prompt_gbpPrompt_setup() {
	# Pure's files, async included, are autoloaded from here
	local dir=$prompt_gbpPrompt_state[dir]
	(( $fpath[(Ie)$dir] )) || fpath+=($dir)
	source $dir/pure.zsh "$@" || return

	typeset -gA prompt_pure_colors_default prompt_pure_colors
	prompt_pure_colors_default+=(
		conda                35
		execution_time       red
		git:arrow            226
		git:branch           208
		git:branch:cached    172
		git:dirty            226
		host                 75
		path                 218
		prompt:preprompt     218
		prompt:success       green
		pyenv                47
		pyenv:global         red
		user                 81
		user:root            198
	)
	prompt_pure_colors=("${(@kv)prompt_pure_colors_default}")
	prompt_pure_set_path_separator

	# Nerd Font arrows
	typeset -g PURE_GIT_DOWN_ARROW=${PURE_GIT_DOWN_ARROW-$'ﰬ'}
	typeset -g PURE_GIT_UP_ARROW=${PURE_GIT_UP_ARROW-$'ﰵ'}

	# The pyenv version and conda env (psvar[24] and [25]), set before
	# Pure's precmd draws the preprompt
	typeset -ga precmd_functions
	precmd_functions=(${precmd_functions:#prompt_gbpPrompt_precmd})
	local i=${precmd_functions[(ie)prompt_pure_precmd]}
	precmd_functions[i,i-1]=(prompt_gbpPrompt_precmd)

	# Pure's PROMPT (see prompt_pure_setup for the psvar entries it uses),
	# with the segments in gbpPrompt's order
	local hostname_part=''
	if (( prompt_pure_state[show_host] )); then
		hostname_part='%F{$prompt_pure_colors[host]}@%m%f'
	fi
	PROMPT='%(22V.%F{$prompt_pure_colors[custom:prefix]}%22v%f .)'
	PROMPT+='%(12V.%F{$prompt_pure_colors[suspended_jobs]}%12v%f .)'
	PROMPT+='${${prompt_pure_path_separator_dimmed:+$(prompt_pure_render_dimmed_path)}:-${prompt_pure_path_segment}}'
	PROMPT+='%(13V. %F{$prompt_pure_colors['"${prompt_pure_state[user_color]:-user}"']}%n%f'"${hostname_part}"'.)'
	PROMPT+='%(14V. %F{${prompt_pure_git_branch_color}}'$'''%14v%f%(15V.%F{$prompt_pure_colors[git:dirty]}%15v%f.)%(17V.%F{$prompt_pure_colors[git:arrow]}%17v%f.).)'
	PROMPT+='%(16V. %F{$prompt_pure_colors[git:action]}%16v%f.)'
	PROMPT+='%(18V. %F{$prompt_pure_colors[git:stash]}%18v%f.)'
	PROMPT+='%(24V. %F{$prompt_pure_colors[$prompt_gbpPrompt_pyenv_color]}'$'''%24v%f.)'
	PROMPT+='%(25V. %F{$prompt_pure_colors[conda]}'$'''%25v%f.)'
	PROMPT+='%(21V. %F{$prompt_pure_colors[node_version]}%21v%f.)'
	PROMPT+='%(19V. %F{$prompt_pure_colors[execution_time]}%19v%f.)'
	PROMPT+='%(23V. %F{$prompt_pure_colors[custom:suffix]}%23v%f.)'
	PROMPT+='${prompt_newline}'

	# The prompt line: the presymbol, then the prompt symbol, red after a
	# failed command
	local prompt_indicator='%F{$prompt_pure_colors[prompt:preprompt]}${GBPPROMPT_PROMPT_PRESYMBOL//\%/%%}%f'
	prompt_indicator+='%(?.%F{$prompt_pure_colors[prompt:success]}.%F{$prompt_pure_colors[prompt:error]})${prompt_pure_state[prompt]}%f '
	PROMPT+=$prompt_indicator
	PROMPT2='%F{$prompt_pure_colors[prompt:continuation]}... %(1_.%_ .%_)%f'$prompt_indicator
}

prompt_gbpPrompt_setup "$@"
