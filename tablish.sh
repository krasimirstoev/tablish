#!/usr/bin/env bash

# prevent double sourcing
if [ -n "${tablish_loaded:-}" ]; then
  return
fi
tablish_loaded=1

# internal state
tablish_headers=()
tablish_rows=()
tablish_initialized=0

#
# helpers
#

tablish_error() {
  printf "tablish error: %s\n" "$1" >&2
}

tablish_sanitize() {
  local value="$1"

  # replace tabs with spaces
  value="${value//$'\t'/ }"

  # replace newlines with spaces
  value="${value//$'\n'/ }"

  # strip carriage returns
  value="${value//$'\r'/ }"

  printf "%s" "$value"
}

tablish_repeat() {
  printf "%${2}s" | tr ' ' "$1"
}

#
# public api
#

tablish_init() {
  tablish_headers=()
  tablish_rows=()
  tablish_initialized=1
}

tablish_headers_set() {
  if [ "$tablish_initialized" -ne 1 ]; then
    tablish_error "call tablish_init before setting headers"
    return 1
  fi

  if [ "${#tablish_rows[@]}" -ne 0 ]; then
    tablish_error "headers must be set before adding rows"
    return 1
  fi

  tablish_headers=()
  for h in "$@"; do
    tablish_headers+=("$(tablish_sanitize "$h")")
  done
}

tablish_row_add() {
  if [ "$tablish_initialized" -ne 1 ]; then
    tablish_error "call tablish_init before adding rows"
    return 1
  fi

  if [ "${#tablish_headers[@]}" -eq 0 ]; then
    tablish_error "headers must be set before adding rows"
    return 1
  fi

  if [ "$#" -ne "${#tablish_headers[@]}" ]; then
    tablish_error "column count mismatch (expected ${#tablish_headers[@]}, got $#)"
    return 1
  fi

  local sanitized=()
  for cell in "$@"; do
    sanitized+=("$(tablish_sanitize "$cell")")
  done

  tablish_rows+=("$(IFS=$'\t'; printf "%s" "${sanitized[*]}")")
}

tablish_render() {
  if [ "$tablish_initialized" -ne 1 ]; then
    tablish_error "call tablish_init before render"
    return 1
  fi

  if [ "${#tablish_headers[@]}" -eq 0 ]; then
    tablish_error "no headers defined"
    return 1
  fi

  local cols widths i row cells w

  cols=${#tablish_headers[@]}
  widths=()

  # column widths from headers
  for ((i=0; i<cols; i++)); do
    widths[$i]=${#tablish_headers[$i]}
  done

  # column widths from rows
  for row in "${tablish_rows[@]}"; do
    IFS=$'\t' read -r -a cells <<< "$row"

    if [ "${#cells[@]}" -ne "$cols" ]; then
      tablish_error "internal column mismatch"
      return 1
    fi

    for ((i=0; i<cols; i++)); do
      [ "${#cells[$i]}" -gt "${widths[$i]}" ] && widths[$i]=${#cells[$i]}
    done
  done

  # top border
  printf "+"
  for w in "${widths[@]}"; do
    printf "%s+" "$(tablish_repeat "-" $((w+2)))"
  done
  printf "\n"

  # header row
  printf "|"
  for ((i=0; i<cols; i++)); do
    printf " %-*s |" "${widths[$i]}" "${tablish_headers[$i]}"
  done
  printf "\n"

  # header separator
  printf "+"
  for w in "${widths[@]}"; do
    printf "%s+" "$(tablish_repeat "-" $((w+2)))"
  done
  printf "\n"

  # data rows
  for row in "${tablish_rows[@]}"; do
    IFS=$'\t' read -r -a cells <<< "$row"
    printf "|"
    for ((i=0; i<cols; i++)); do
      printf " %-*s |" "${widths[$i]}" "${cells[$i]}"
    done
    printf "\n"
  done

  # bottom border
  printf "+"
  for w in "${widths[@]}"; do
    printf "%s+" "$(tablish_repeat "-" $((w+2)))"
  done
  printf "\n"
}
