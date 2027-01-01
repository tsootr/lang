# The completion of @PROGRAM@ for fish.

# What the option $argv[2] takes after the command $argv[1].
function __@WORD@_takes
    switch "$argv[1] $argv[2]"
        @OPTIONS@
    end
end

# The number of the command $argv[2] below the command $argv[1].
function __@WORD@_enters
    switch "$argv[1] $argv[2]"
        @COMMANDS@
        case '*'
            return 1
    end
end

# The values of the list $argv[1] for the text $argv[3]. $argv[2] stands before each.
function __@WORD@_values
    switch $argv[1]
        case files
            for file in (__fish_complete_path "$argv[3]")
                echo -- "$argv[2]$file"
            end
        @LISTS@
    end
end

function __@WORD@_complete
    set -l at 0
    set -l place 0
    set -l wanted ''
    set -l only_places ''
    set -l repeats ''
    set -l below
    set -l flags
    set -l places
    set -l before (commandline -opc)
    set -e before[1]
    set -l cur (commandline -ct | string collect)
    set -l front ''
    for word in $before
        if test -n "$wanted"
            set wanted ''
        else if test -z "$only_places" -a "x$word" = x--
            set only_places 1
        else if test -z "$only_places"; and string match -qr -- '^-.' "$word"
            set wanted (__@WORD@_takes $at "$word" | string collect)
        else if test -z "$only_places"; and set -l number (__@WORD@_enters $at "$word")
            set at $number
            set place 0
        else
            set place (math $place + 1)
        end
    end
    if test -z "$wanted$only_places"; and string match -q -- '--*=*' "$cur"
        set -l parts (string split -m 1 = -- "$cur")
        set wanted (__@WORD@_takes $at "$parts[1]" | string collect)
        test -n "$wanted"; or set wanted nothing
        set front "$parts[1]="
        set cur "$parts[2]"
    end
    switch $at
        @LEVELS@
    end
    if test -n "$wanted"
        __@WORD@_values $wanted "$front" "$cur"
    else if test -z "$only_places"; and string match -q -- '-*' "$cur"
        printf '%s\n' $flags
    else if test -z "$only_places" -a (count $below) -gt 0
        printf '%s\n' $below
    else if test $place -lt (count $places)
        __@WORD@_values $places[(math $place + 1)] '' "$cur"
    else if test -n "$repeats"
        __@WORD@_values $places[-1] '' "$cur"
    end
end

complete -c @PROGRAM@ -f -a '(__@WORD@_complete)'
