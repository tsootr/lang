# The completion of @PROGRAM@ for Bash.

# What the option $2 takes after the command $1.
_@WORD@_takes() {
    case "$1 $2" in
        @OPTIONS@
        *) REPLY= ;;
    esac
}

# The number of the command $2 below the command $1.
_@WORD@_enters() {
    case "$1 $2" in
        @COMMANDS@
        *) return 1 ;;
    esac
}

# The values of the list $1.
_@WORD@_values() {
    case $1 in
        files) compopt -o default ;;
        @LISTS@
    esac
}

_@WORD@() {
    local REPLY word i cur=${COMP_WORDS[COMP_CWORD]}
    local at=0 place=0 wanted= only_places= repeats=
    local all=() below=() flags=() places=()
    COMPREPLY=()
    for ((i = 1; i < COMP_CWORD; i++)); do
        word=${COMP_WORDS[i]}
        if [[ $word == '=' ]]; then
            # Bash takes `--name=value` for three words.
            wanted=${wanted:-nothing}
        elif [[ -n $wanted ]]; then
            wanted=
        elif [[ -z $only_places && $word == -- ]]; then
            only_places=1
        elif [[ -z $only_places && $word == -?* ]]; then
            _@WORD@_takes "$at" "$word"
            wanted=$REPLY
        elif [[ -z $only_places ]] && _@WORD@_enters "$at" "$word"; then
            at=$REPLY
            place=0
        else
            place=$((place + 1))
        fi
    done
    if [[ $cur == '=' ]]; then
        cur=
        wanted=${wanted:-nothing}
    fi
    case $at in
        @LEVELS@
    esac
    if [[ -n $wanted ]]; then
        _@WORD@_values "$wanted"
    elif [[ -z $only_places && $cur == -* ]]; then
        all=("${flags[@]}")
    elif [[ -z $only_places && ${#below[@]} -gt 0 ]]; then
        all=("${below[@]}")
    elif ((place < ${#places[@]})); then
        _@WORD@_values "${places[place]}"
    elif [[ -n $repeats ]]; then
        _@WORD@_values "${places[${#places[@]} - 1]}"
    fi
    for word in "${all[@]}"; do
        if [[ $word == "$cur"* ]]; then COMPREPLY+=("$word"); fi
    done
}

complete -F _@WORD@ @PROGRAM@
