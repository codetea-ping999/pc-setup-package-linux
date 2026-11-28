#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
available_profiles=(base dev cloud security ai)
selected_profiles=()
manager=""
dry_run=false
assume_yes=false

usage() {
  printf 'Usage: %s [--dry-run] [--yes] [--manager apt|dnf|pacman] [base|dev|cloud|security|ai|all ...]\n' "$0"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) dry_run=true; shift ;;
    --yes) assume_yes=true; shift ;;
    --manager)
      if [[ $# -lt 2 ]]; then printf '%s\n' '--manager needs a value' >&2; exit 2; fi
      manager="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    all) selected_profiles=("${available_profiles[@]}"); shift ;;
    base|dev|cloud|security|ai)
      if [[ " ${selected_profiles[*]} " != *" $1 "* ]]; then
        selected_profiles+=("$1")
      fi
      shift ;;
    *) printf 'Unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
done

if [[ ${#selected_profiles[@]} -eq 0 ]]; then
  selected_profiles=(base)
fi

if [[ -z "$manager" ]]; then
  if command -v apt-get >/dev/null 2>&1; then manager=apt
  elif command -v dnf >/dev/null 2>&1; then manager=dnf
  elif command -v pacman >/dev/null 2>&1; then manager=pacman
  else printf 'Supported package manager not found (apt-get/dnf/pacman).\n' >&2; exit 1
  fi
fi

case "$manager" in
  apt|dnf|pacman) ;;
  *) printf 'Unsupported package manager: %s\n' "$manager" >&2; exit 2 ;;
esac

declare -a packages=()
declare -A seen=()
for profile in "${selected_profiles[@]}"; do
  file="$script_dir/packages/$manager/$profile.txt"
  if [[ ! -f "$file" ]]; then
    printf 'Missing manifest: %s\n' "$file" >&2
    exit 1
  fi
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    read -r package extra <<< "$line"
    if [[ -z "${package:-}" ]]; then continue; fi
    if [[ -n "${extra:-}" || ! "$package" =~ ^[A-Za-z0-9][A-Za-z0-9+._-]*$ ]]; then
      printf 'Invalid package entry in %s: %s\n' "$file" "$line" >&2
      exit 1
    fi
    if [[ ! -v seen["$package"] ]]; then
      packages+=("$package")
      seen["$package"]=1
    fi
  done < "$file"
done

printf 'Package manager: %s\n' "$manager"
printf 'Profiles: %s\n' "${selected_profiles[*]}"
printf 'Packages (%s): %s\n' "${#packages[@]}" "${packages[*]}"

if [[ "$dry_run" == true ]]; then
  case "$manager" in
    apt) printf '[DRY RUN] apt-get update && apt-get install %s\n' "${packages[*]}" ;;
    dnf) printf '[DRY RUN] dnf install %s\n' "${packages[*]}" ;;
    pacman) printf '[DRY RUN] pacman -S --needed %s\n' "${packages[*]}" ;;
  esac
  exit 0
fi

case "$manager" in
  apt) executable=apt-get ;;
  dnf) executable=dnf ;;
  pacman) executable=pacman ;;
esac

if ! command -v "$executable" >/dev/null 2>&1; then
  printf 'Package manager executable not found: %s\n' "$executable" >&2
  exit 1
fi

privilege=()
if [[ $EUID -ne 0 ]]; then
  if ! command -v sudo >/dev/null 2>&1; then
    printf 'sudo is required to install packages as a non-root user.\n' >&2
    exit 1
  fi
  privilege=(sudo)
fi

confirmation=()
if [[ "$assume_yes" == true ]]; then
  case "$manager" in
    apt|dnf) confirmation=(-y) ;;
    pacman) confirmation=(--noconfirm) ;;
  esac
fi

case "$manager" in
  apt)
    "${privilege[@]}" apt-get update
    "${privilege[@]}" apt-get install "${confirmation[@]}" -- "${packages[@]}"
    ;;
  dnf) "${privilege[@]}" dnf install "${confirmation[@]}" -- "${packages[@]}" ;;
  pacman) "${privilege[@]}" pacman -S --needed "${confirmation[@]}" -- "${packages[@]}" ;;
esac

printf 'Setup completed.\n'
