#compdef @PROGRAM@
# The completion of @PROGRAM@ for Zsh.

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
        files) _files ;;
        @LISTS@
        *) return 1 ;;
    esac
}

_@WORD@() {
    local REPLY word cur=$words[CURRENT]
    local -i i at=0 place=0
    local wanted= only_places= repeats=
    local -a below flags places
    for ((i = 2; i < CURRENT; i++)); do
        word=$words[i]
        if [[ -n $wanted ]]; then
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
    if [[ -z $wanted && -z $only_places && $cur == --*=* ]]; then
        _@WORD@_takes "$at" "${cur%%=*}"
        wanted=${REPLY:-nothing}
        compset -P 1 '*='
    fi
    case $at in
        @LEVELS@
    esac
    if [[ -n $wanted ]]; then
        _@WORD@_values "$wanted"
    elif [[ -z $only_places && $cur == -* ]]; then
        _describe -o option flags
    elif [[ -z $only_places && $#below -gt 0 ]]; then
        _describe command below
    elif ((place < $#places)); then
        _@WORD@_values "$places[place + 1]"
    elif [[ -n $repeats ]]; then
        _@WORD@_values "$places[-1]"
    else
        return 1
    fi
}

if [[ $funcstack[1] == _@WORD@ ]]; then
    _@WORD@ "$@"
else
    compdef _@WORD@ @PROGRAM@
fi
