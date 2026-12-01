#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
available_profiles=(base dev cloud security ai shell)
selected_profiles=()
manager=""
dry_run=false
assume_yes=false
preset=""
list_only=false

usage() {
  printf 'Usage: %s [--dry-run|--list] [--yes] [--manager apt|dnf|pacman] [--preset minimal|fullstack|ai-lab] [base|dev|cloud|security|ai|shell|all ...]\n' "$0"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) dry_run=true; shift ;;
    --list) list_only=true; shift ;;
    --yes) assume_yes=true; shift ;;
    --preset)
      if [[ $# -lt 2 ]]; then printf '%s\n' '--preset needs a value' >&2; exit 2; fi
      preset="$2"; shift 2 ;;
    --manager)
      if [[ $# -lt 2 ]]; then printf '%s\n' '--manager needs a value' >&2; exit 2; fi
      manager="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    all) selected_profiles=("${available_profiles[@]}"); shift ;;
    base|dev|cloud|security|ai|shell)
      if [[ " ${selected_profiles[*]} " != *" $1 "* ]]; then
        selected_profiles+=("$1")
      fi
      shift ;;
    *) printf 'Unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
done

if [[ -n "$preset" && ${#selected_profiles[@]} -gt 0 ]]; then
  printf '%s\n' 'Use either --preset or profiles, not both.' >&2
  exit 2
fi

if [[ -n "$preset" ]]; then
  case "$preset" in
    minimal) selected_profiles=(base) ;;
    fullstack) selected_profiles=(base dev cloud shell) ;;
    ai-lab) selected_profiles=(base dev ai security shell) ;;
    *) printf 'Unknown preset: %s\n' "$preset" >&2; exit 2 ;;
  esac
fi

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
declare -A optional=()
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
    # A package may be marked `optional` (e.g. `chezmoi optional`): it is installed only when the
    # package manager can find it, and skipped with a notice otherwise.
    if [[ "${extra:-}" == "optional" ]]; then
      optional["$package"]=1
      extra=""
    fi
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

if [[ "$list_only" == true ]]; then
  printf '%s\n' "${packages[@]}"
  exit 0
fi

if [[ "${#optional[@]}" -gt 0 ]]; then
  printf 'Optional (skipped if the repository does not provide them): %s\n' "${!optional[*]}"
fi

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

if [[ "$manager" == apt ]]; then
  # Official repositories of some releases (e.g. Ubuntu 24.04) lack awscli or chezmoi; one missing
  # package would abort the whole transaction, so drop unavailable optional ones up front.
  "${privilege[@]}" apt-get update
  available=()
  for package in "${packages[@]}"; do
    if [[ -v optional["$package"] ]] && ! apt-cache show "$package" >/dev/null 2>&1; then
      printf 'Skipping optional package not available on this release: %s (install it another way, e.g. snap or the upstream installer)\n' "$package" >&2
    else
      available+=("$package")
    fi
  done
  packages=("${available[@]}")
fi

case "$manager" in
  apt)
    "${privilege[@]}" apt-get install "${confirmation[@]}" -- "${packages[@]}"
    ;;
  dnf) "${privilege[@]}" dnf install "${confirmation[@]}" -- "${packages[@]}" ;;
  pacman) "${privilege[@]}" pacman -S --needed "${confirmation[@]}" -- "${packages[@]}" ;;
esac

printf 'Setup completed.\n'
