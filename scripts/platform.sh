#!/usr/bin/env bash
# [CI-WINDOWS] The one place scripts learn what differs on Windows under Git Bash: native executables end in .exe,
# and a search path a native tool reads (LEAN_PATH) joins Windows-form directories with ';'. Source it.
case "$(uname -s)" in
    MINGW* | MSYS* | CYGWIN*)
        export exe=.exe
        native_path() { cygpath -w "$1"; }
        path_sep=';' ;;
    *)
        export exe=
        native_path() { printf '%s' "$1"; }
        path_sep=':' ;;
esac
# `dir` ahead of the search path `rest` the native tool already prints in its own form.
search_path() { printf '%s%s%s' "$(native_path "$1")" "$path_sep" "$2"; }
