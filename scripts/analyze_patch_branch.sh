#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <repo_url> <branch> [base_branch]"
  echo "Example: $0 https://github.com/vc-teahouse/android_kernel_oppo_msm8937.git PATCH-1 lineage-17.1"
  exit 1
fi

repo_url="$1"
branch="$2"
base_branch="${3:-}"
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT

printf 'Cloning %s ...\n' "$repo_url"
git -C "$workdir" clone --no-checkout --filter=blob:none "$repo_url" repo

printf 'Fetching branch %s ...\n' "$branch"
git -C "$workdir/repo" fetch origin "$branch":"$branch"

if [[ -z "$base_branch" ]]; then
  base_branch="$(git -C "$workdir/repo" for-each-ref --format='%(refname:short)' refs/remotes/origin/HEAD | sed 's#^origin/##')"
fi

printf 'Using base branch: %s\n' "$base_branch"
git -C "$workdir/repo" fetch origin "$base_branch":"$base_branch"

merge_base="$(git -C "$workdir/repo" merge-base "$base_branch" "$branch")"

printf '\n=== Commit summary ===\n'
git -C "$workdir/repo" log --oneline --decorate "$merge_base".."$branch"

printf '\n=== File-level diffstat ===\n'
git -C "$workdir/repo" diff --stat "$merge_base".."$branch"

printf '\n=== KernelSU/security related touched files ===\n'
git -C "$workdir/repo" diff --name-only "$merge_base".."$branch" \
  | rg -i 'kernelsu|ksu|selinux|security|overlayfs|susfs|sucompat|apatch' || true

printf '\n=== Potentially risky APIs in diff ===\n'
git -C "$workdir/repo" diff "$merge_base".."$branch" \
  | rg -n 'setenforce|avc|capable\(|prctl|ptrace|overlayfs|proc_create|cred|task_struct|seccomp|hide|unshare|mount' || true

printf '\nDone.\n'
