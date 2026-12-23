#!/usr/bin/env bash
# pending.sh reports which commits on the base branch are not live yet.
#
# Usage:
#   pending.sh [--live <ref>] [<repo>]   one repository in detail (default: .)
#   pending.sh --all [<dir>]             one row per releasable repository in <dir>
#                                        (default: beside this repo's main checkout)
#   pending.sh --history [<repo>]        the deploys, newest first, and the last good one
#
# --live names the live commit when a platform reports it and the repo cannot.
#
# It fetches, then reads refs only. It never touches a working tree.
# Requires git. Uses gh, when it is usable, for GitHub deployments and open PRs.
# Bash 3.2 compatible.
set -uo pipefail

FETCH_LIMIT=${SHIPKIT_FETCH_LIMIT:-30}   # seconds for each network call
JOBS=8                                   # repositories surveyed at once
LIST_MAX=200                             # commit subjects printed in detail
RELEASE_RE='^v?[0-9]+\.[0-9]+\.[0-9]+$'
NOW=$(date +%s)

die() { echo "pending.sh: $*" >&2; exit 2; }

limited() {
  if command -v timeout >/dev/null 2>&1; then timeout "$FETCH_LIMIT" "$@"
  elif command -v gtimeout >/dev/null 2>&1; then gtimeout "$FETCH_LIMIT" "$@"
  elif command -v perl >/dev/null 2>&1; then perl -e 'alarm shift; exec @ARGV' "$FETCH_LIMIT" "$@"
  else "$@"; fi
}

age() {
  local s=$((NOW - $1))
  if [ "$s" -lt 3600 ]; then echo "<1h"
  elif [ "$s" -lt 86400 ]; then echo "$((s / 3600))h"
  else echo "$((s / 86400))d"; fi
}

# count 1 commit -> "1 commit", count 2 fix es -> "2 fixes"
count() { if [ "$1" -eq 1 ]; then echo "$1 $2"; else echo "$1 $2${3:-s}"; fi; }

add_note() { notes="${notes:+$notes; }$1"; }

common_dir() { (cd "$1" 2>/dev/null && cd "$(git rev-parse --git-common-dir 2>/dev/null)" 2>/dev/null && pwd -P); }

# Read before the fetch: a failed fetch empties FETCH_HEAD.
last_fetch() {
  local f t
  f=$(g rev-parse --git-path FETCH_HEAD)
  case $f in /*) ;; *) f="$repo/$f" ;; esac
  if [ -s "$f" ]; then
    t=$(stat -c %Y "$f" 2>/dev/null || stat -f %m "$f" 2>/dev/null)
  else
    t=$(g reflog show --date=unix -1 --format=%gd "$base" -- 2>/dev/null | sed -n 's/.*@{\([0-9]*\)}.*/\1/p')
  fi
  echo "${t:-}"
}

g() { git -C "$repo" "$@"; }

# Migration files that <to> holds and <from> does not.
new_migrations() {
  g diff --no-renames --diff-filter=A --name-only "$1" "$2" \
    | grep -E '(^|/)(migrations?|migrate)/.*\.(sql|py|rb|js|ts|php|go)$' \
    | grep -vE '(__init__\.py|\.down\.sql|\.(test|spec)\.[jt]s)$'
}

# Files that declare environment keys, in <ref>.
env_examples() { g ls-tree -r --name-only "$1" | grep -E '(^|/)(\.env|\.dev\.vars|env)([._-][A-Za-z0-9_-]+)*[._-](example|sample|template|dist)$'; }
env_schemas() { g ls-tree -r --name-only "$1" | grep -E '(^|/)env([.-][A-Za-z0-9_-]+)*\.(ts|js|mjs|py)$' | grep -vE '\.(test|spec|d)\.'; }

# KEY<tab>default for each key that an example file in <ref> lists.
env_defaults() {
  local f
  env_examples "$1" | while IFS= read -r f; do g show "$1:$f"; done \
    | sed -nE 's/^#? ?(export )?([A-Z][A-Z0-9_]+)=(.*)$/\2	\3/p' | tr -d '\r' | LC_ALL=C sort -u
}

# Every key that an example file, an env schema, or the code in <ref> names.
env_keys() {
  local f
  {
    env_defaults "$1" | cut -f1
    env_schemas "$1" | while IFS= read -r f; do g show "$1:$f"; done \
      | sed -nE "s/^[[:space:]]*[\"']?([A-Z][A-Z0-9_]+)[\"']?[[:space:]]*:.*/\1/p"
    g grep -hIoE '(process\.env|import\.meta\.env|Bun\.env)\.[A-Z][A-Z0-9_]+|(os\.environ(\.get)?|os\.getenv|os\.Getenv|ENV\.fetch|ENV|getenv)[[(]["'"'"'][A-Z][A-Z0-9_]+' "$1" \
      -- ':!*.md' ':!*.test.*' ':!*.spec.*' 2>/dev/null | sed -E 's/.*[^A-Z0-9_]([A-Z][A-Z0-9_]+)$/\1/'
  } | LC_ALL=C sort -u
}

# new, changed, and removed keys between <from> and <to>. Names only, never a default.
env_changes() {
  local old new
  old=$(env_keys "$1") new=$(env_keys "$2")
  LC_ALL=C comm -13 <(printf '%s\n' "$old") <(printf '%s\n' "$new") | sed '/^$/d; s/^/new      /'
  LC_ALL=C comm -3 <(env_defaults "$1") <(env_defaults "$2") | sed 's/^	//' | cut -f1 | LC_ALL=C sort -u \
    | LC_ALL=C comm -12 - <(LC_ALL=C comm -12 <(printf '%s\n' "$old") <(printf '%s\n' "$new")) | sed '/^$/d; s/^/changed  /'
  LC_ALL=C comm -23 <(printf '%s\n' "$old") <(printf '%s\n' "$new") | sed '/^$/d; s/^/removed  /'
}

# Changed files whose diff can say what a key needs.
env_files() {
  g diff --no-renames --name-only "$1" "$2" | LC_ALL=C sort \
    | LC_ALL=C comm -12 - <({ env_examples "$1"; env_examples "$2"; env_schemas "$1"; env_schemas "$2"; } | LC_ALL=C sort -u)
}

# Commits that are live but sit off the base's first-parent line: a hotfix branch,
# before or after its merge back.
side_commits() {
  local fork
  fork=$(g rev-list --first-parent "$2" --not "$1" | tail -n 1)
  if [ -n "$fork" ]; then fork=$(g rev-parse -q --verify "$fork^1") || return 0; else fork=$2; fi
  g rev-list --no-merges "$1" --not "$fork"
}

patch_ids() { g diff-tree --stdin -p --root --no-ext-diff | git patch-id --stable; }

# Pending commits whose change a hotfix already took live, as full SHAs. A copy has
# the same patch, or the "cherry picked from" line that cherry-pick -x writes.
already_live() {
  local side ids id sha
  side=$(side_commits "$1" "$2")
  [ -n "$side" ] || return 0
  ids=$(printf '%s\n' "$side" | patch_ids | cut -d' ' -f1)
  g rev-list --no-merges "$1..$2" | patch_ids | while read -r id sha; do
    grep -qxF "$id" <<<"$ids" && echo "$sha"
  done
  printf '%s\n' "$side" | g log --no-walk --stdin --format=%B \
    | sed -n 's/^(cherry picked from commit \([0-9a-f]\{40,\}\))$/\1/p'
}

# The commit a rollback marker took offline: its Bad-commit line, else the marker before it.
rolled_back_from() {
  local bad
  bad=$(g for-each-ref --format='%(contents)' "refs/tags/$1" | sed -n 's/^Bad-commit: *//p' | sed -n 1p)
  [ -n "$bad" ] || bad=$(g for-each-ref --sort=-creatordate --format='%(refname:strip=2)' \
    'refs/tags/deploy-[0-9]*' 'refs/tags/rollback-[0-9]*' | awk -v tag="$1" 'seen && !n++; $0 == tag { seen = 1 }')
  [ -n "$bad" ] && g rev-parse -q --verify "$bad^{commit}"
}

fetch() {
  export GIT_TERMINAL_PROMPT=0
  if [ -z "${GIT_SSH_COMMAND:-}${GIT_SSH:-}" ] && [ -z "$(g config core.sshCommand)" ]; then
    export GIT_SSH_COMMAND="ssh -o BatchMode=yes"
  fi
  local seen
  seen=$(last_fetch)
  limited git -C "$repo" fetch --quiet --no-recurse-submodules --tags origin >/dev/null 2>&1 </dev/null && return
  # A local tag that differs from the remote one fails --tags but not a plain fetch.
  if limited git -C "$repo" fetch --quiet --no-recurse-submodules origin >/dev/null 2>&1 </dev/null; then
    add_note "some tags did not update"
  elif [ -n "$seen" ]; then
    add_note "stale since $(date -u -d "@$seen" +%Y-%m-%d 2>/dev/null || date -u -r "$seen" +%Y-%m-%d), fetch failed"
  else
    add_note "stale, fetch failed"
  fi
}

resolve_base() {
  base=$(g symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)
  if [ -z "$base" ] || ! g rev-parse -q --verify "$base^{commit}" >/dev/null 2>&1; then
    base=
    local b
    for b in origin/main origin/master; do
      g rev-parse -q --verify "$b^{commit}" >/dev/null 2>&1 && { base=$b; break; }
    done
  fi
}

# The newest successful production deployment GitHub knows, as a SHA.
github_live() {
  command -v gh >/dev/null 2>&1 || return 1
  local ids id sha state
  ids=$(cd "$repo" && limited gh api 'repos/{owner}/{repo}/deployments?per_page=100' \
    --jq '[.[] | select(.environment | test("^prod"; "i"))][:5][] | "\(.id) \(.sha)"' 2>/dev/null </dev/null) || return 1
  while read -r id sha; do
    [ -n "$id" ] || continue
    state=$(cd "$repo" && limited gh api "repos/{owner}/{repo}/deployments/$id/statuses?per_page=1" \
      --jq '.[0].state // ""' 2>/dev/null </dev/null) || return 1
    [ "$state" = success ] && { echo "$sha"; return 0; }
  done <<<"$ids"
  return 0
}

# Sets every field the two printers read. Returns 1 for a repo with no sign of
# a release or a deploy.
survey() {
  repo=$1 live_arg=${2:-}
  notes= bad= base= live= source= live_at= version= stuck= verdict= reason=
  total=0 feats=0 fixes=0 unparsed=0 other=0 migrations=0 oldest_fix= oldest= log= mig_files=
  local hold=0 dup has_deploy_cmd=0 t sha kind

  if ! g remote get-url origin >/dev/null 2>&1; then
    [ -n "$(g tag --list 'deploy-[0-9]*' 'rollback-[0-9]*' 'v[0-9]*')" ] || return 1
    verdict=UNKNOWN reason="no origin remote"; return 0
  fi

  resolve_base
  fetch
  resolve_base

  [ "$(g rev-parse --is-shallow-repository)" = true ] && add_note "shallow clone, counts can be wrong"
  if [ -n "$base" ]; then
    # Buffered: under pipefail, grep -q can fail a match by closing the pipe early.
    t=$(g show "$base:package.json" 2>/dev/null)
    grep -qE '"deploy(:[A-Za-z0-9:_-]+)?"[[:space:]]*:' <<<"$t" && has_deploy_cmd=1
  fi

  # Live commit, best evidence first.
  if [ -n "$live_arg" ]; then
    live=$(g rev-parse -q --verify "$live_arg^{commit}") || { verdict=UNKNOWN reason="$live_arg is not a commit in this clone"; return 0; }
    source="given: $live_arg"
  fi
  if [ -z "$live" ]; then
    t=$(g for-each-ref --sort=-creatordate --count=1 --format='%(refname:strip=2)' 'refs/tags/deploy-[0-9]*' 'refs/tags/rollback-[0-9]*')
    if [ -n "$t" ]; then
      live=$(g rev-parse -q --verify "refs/tags/$t^{commit}") source=$t
      live_at=$(g for-each-ref --format='%(creatordate:unix)' "refs/tags/$t")
    fi
  fi
  if [ -z "$live" ]; then
    if sha=$(github_live); then
      if [ -n "$sha" ]; then
        live=$(g rev-parse -q --verify "$sha^{commit}") \
          || { verdict=UNKNOWN reason="GitHub reports ${sha:0:7} live, but this clone does not have it"; return 0; }
        source="GitHub deployment"
      fi
    else
      add_note "GitHub deployments not checked"
    fi
  fi
  if [ -z "$live" ] && [ -n "$base" ]; then
    t=$(g for-each-ref --sort=-creatordate --merged="$base" --format='%(refname:strip=2)' refs/tags | grep -E "$RELEASE_RE" | sed -n 1p)
    if [ "$has_deploy_cmd" = 1 ]; then
      verdict=UNKNOWN reason="a deploy command exists, but nothing records a deploy"; return 0
    elif [ -n "$t" ]; then
      live=$(g rev-parse -q --verify "refs/tags/$t^{commit}") source="release tag $t"
      live_at=$(g for-each-ref --format='%(creatordate:unix)' "refs/tags/$t")
    fi
  fi
  [ -n "$live" ] || {
    [ "$has_deploy_cmd" = 1 ] || [ -n "$(g tag --list | grep -E "$RELEASE_RE")" ] || {
      verdict=UNKNOWN reason="no deploy, no deployment, and no release found"; return 1; }
    verdict=UNKNOWN reason="no source names the live commit"; return 0; }
  [ -n "$base" ] || { verdict=UNKNOWN reason="no base branch found on origin"; return 0; }

  [ -n "$live_at" ] || live_at=$(g show -s --format=%ct "$live")
  version=$(g tag --points-at "$live" | grep -E "$RELEASE_RE" | tail -n 1)
  [ -n "$version" ] || version=$(g rev-parse --short "$live")

  # A release tag that no deploy ever carried. A rolled-back release was carried.
  case $source in deploy-*|rollback-*)
    t=$(g for-each-ref --sort=-creatordate --format='%(refname:strip=2)' refs/tags | grep -E "$RELEASE_RE" | sed -n 1p)
    if [ -n "$t" ] && [ -z "$(g tag --contains "$t" --list 'deploy-[0-9]*' 'rollback-[0-9]*')" ]; then stuck=$t; fi ;;
  esac
  case $source in rollback-*)
    bad=$(rolled_back_from "$source")
    if [ -z "$bad" ] || [ "$bad" = "$live" ]; then bad=; add_note "rolled back"
    elif ! g merge-base --is-ancestor "$bad" "$base"; then bad=
    elif g log --format=%s "$bad..$base" | grep -iE '^(revert|fix|hotfix)(\(|!|:)|^revert "' >/dev/null; then
      add_note "$(g rev-parse --short "$bad") was rolled back, so check that ${base#origin/} repairs it"
    else hold=1; fi ;;
  esac

  dup=$(already_live "$live" "$base" | tr '\n' ' ')
  log=$(g log --no-merges --format='%H%x09%ct%x09%h%x09%s' "$live..$base" \
    | awk -F'\t' -v dup="$dup" 'BEGIN { n = split(dup, d, " "); for (i = 1; i <= n; i++) skip[d[i]] = 1 } !($1 in skip)' \
    | cut -f2- | LC_ALL=C tr -d '\000-\010\013-\037\177')
  if [ -n "$log" ]; then
    log=$(printf '%s\n' "$log" | awk -F'\t' -v OFS='\t' '{
      s = $3; for (i = 4; i <= NF; i++) s = s " " $i
      k = "unparsed"
      if (match(s, /^[A-Za-z]+(\([^)]*\))?!?: /)) {
        t = tolower(s); sub(/[^a-z].*/, "", t); h = substr(s, 1, RLENGTH)
        if (t == "feat") k = "feature"
        else if (t ~ /^(fix|hotfix|perf|revert)$/) k = "fix"
        else if (h ~ /!: $/) k = "feature"
        else if (t ~ /^(docs|chore|style|test|build|ci|refactor)$/) k = "other"
      } else if (s ~ /^Revert "/) k = "fix"
      print $1, $2, k, s }')
    while IFS=$'\t' read -r t sha kind _; do
      total=$((total + 1))
      case $kind in
        feature) feats=$((feats + 1)) ;; fix) fixes=$((fixes + 1)) ;;
        unparsed) unparsed=$((unparsed + 1)) ;; *) other=$((other + 1)) ;;
      esac
      if [ "$kind" = fix ]; then { [ -z "$oldest_fix" ] || [ "$t" -lt "$oldest_fix" ]; } && oldest_fix=$t; fi
      { [ -z "$oldest" ] || [ "$t" -lt "$oldest" ]; } && oldest=$t
    done <<<"$log"
  fi

  mig_files=$(new_migrations "$live" "$base")
  # The rolled-back deploy already applied its own migrations.
  [ -n "$bad" ] && [ -n "$mig_files" ] && mig_files=$(grep -xF -f <(new_migrations "$bad" "$base") <<<"$mig_files")
  [ -n "$mig_files" ] && migrations=$(printf '%s\n' "$mig_files" | wc -l | tr -d ' ')

  t=$(g rev-list --count --no-merges "$base..refs/heads/${base#origin/}" 2>/dev/null || echo 0)
  [ "$t" -gt 0 ] && add_note "$(count "$t" "local commit") on ${base#origin/} not pushed"

  if [ -n "$stuck" ]; then verdict=STUCK reason="$stuck is tagged, but no deploy carries it"
  elif [ "$hold" = 1 ]; then
    verdict=HOLD reason="$(g rev-parse --short "$bad") was rolled back, and ${base#origin/} still ships it"
  elif [ "$total" -eq 0 ] && [ "$migrations" -eq 0 ]; then verdict=LIVE reason="nothing is pending"
  elif [ $((feats + fixes + unparsed + migrations)) -gt 0 ]; then
    verdict=DEPLOY reason="$(count "$feats" feature) and $(count "$fixes" fix es) not live"
    [ "$unparsed" -gt 0 ] && reason="$reason, plus $(count "$unparsed" commit) with no type"
    [ "$migrations" -gt 0 ] && reason="$reason, with $(count "$migrations" migration)"
  else verdict=MINOR reason="only docs, tests, refactors, or chores are pending"; fi
  return 0
}

print_detail() {
  local name prs="not checked" n envs files
  name=$(basename "$(dirname "$(common_dir "$repo")")")
  if [ -n "$live" ]; then
    printf '%-10s live %s, %s ago (%s)\n' "$name" "$version" "$(age "$live_at")" "$source"
    printf '%-10s %s: %s, %s, %s other, %s with no type. %s.\n' \
      Pending "$(count "$total" commit)" "$(count "$feats" feature)" "$(count "$fixes" fix es)" \
      "$other" "$unparsed" "$(count "$migrations" "new migration")"
  else
    printf '%-10s live commit unknown\n' "$name"
  fi
  if command -v gh >/dev/null 2>&1; then
    n=$(cd "$repo" && limited gh pr list --state open --limit 200 --json number --jq length 2>/dev/null </dev/null) && prs="$n, not counted above"
  fi
  printf '%-10s %s\n' "Open PRs" "$prs"
  printf '%-10s %s: %s\n' Verdict "$verdict" "$reason"
  [ -n "$notes" ] && printf '%-10s %s\n' Note "$notes"
  if [ $((feats + fixes + unparsed)) -gt 0 ]; then
    printf '\n'
    printf '%s\n' "$log" | awk -F'\t' -v max="$LIST_MAX" '
      $3 != "other" { n++; if (n <= max) printf "  %-8s  %s  %s\n", $3, $2, $4 }
      END { if (n > max) printf "  and %d more\n", n - max }'
  fi
  [ -n "$mig_files" ] && printf '\nMigrations\n%s\n' "$(printf '%s\n' "$mig_files" | sed 's/^/  /')"
  if [ -n "$live" ] && [ -n "$base" ]; then
    envs=$(env_changes "$live" "$base") files=$(env_files "$live" "$base")
    [ -n "$envs" ] && printf '\nEnvironment keys\n%s\n' "$(printf '%s\n' "$envs" | sed 's/^/  /')"
    [ -n "$files" ] && printf '\nEnvironment files changed\n%s\n' "$(printf '%s\n' "$files" | sed 's/^/  /')"
  fi
  return 0
}

# rank, sort key, then the visible columns
print_row() {
  local rank key=9999999999 lived=-
  case $verdict in STUCK) rank=1 ;; HOLD) rank=2 ;; DEPLOY) rank=3 ;; UNKNOWN) rank=4 ;; MINOR) rank=5 ;; *) rank=6 ;; esac
  # Inside a verdict: the oldest pending fix first, then the oldest pending commit.
  if [ -n "$oldest_fix" ]; then key="0$oldest_fix"; elif [ -n "$oldest" ]; then key="1$oldest"; fi
  [ -n "$live_at" ] && lived=$(age "$live_at")
  case $verdict in STUCK|HOLD|UNKNOWN) notes="$reason${notes:+; $notes}" ;; esac
  if [ -n "$live" ]; then
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$rank" "$key" "$(basename "$repo")" "$verdict" \
      "$version" "$lived" "$total" "$feats" "$fixes" "$migrations" "${notes:--}"
  else
    printf '%s\t%s\t%s\t%s\t-\t-\t-\t-\t-\t-\t%s\n' "$rank" "$key" "$(basename "$repo")" "$verdict" "${notes:--}"
  fi
}

survey_all() {
  local dir=$1 pass d c url own seen_ids=$'\n' n=0 skipped=0
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/shipkit.XXXXXX") || die "no temporary directory"
  trap 'rm -rf "$tmp"' EXIT
  # The clone named after its remote goes first, so a second clone cannot hide it.
  for pass in own rest; do for d in "$dir"/*/; do
    d=${d%/}
    # Skip a plain directory that merely sits inside some outer repository.
    [ -e "$d/.git" ] || continue
    c=$(common_dir "$d"); [ -n "$c" ] || continue
    url=$(git -C "$d" remote get-url origin 2>/dev/null)
    own=${url##*/}; own=${own%.git}
    [ "$pass" = rest ] || [ "$own" = "${d##*/}" ] || continue
    # One row per repository: a linked worktree or a second clone repeats it.
    c=${url:-$c}
    case $seen_ids in *$'\n'"$c"$'\n'*) continue ;; esac
    seen_ids="$seen_ids$c"$'\n'
    n=$((n + 1))
    ( if survey "$d"; then print_row >"$tmp/$n.row"; else : >"$tmp/$n.skip"; fi ) &
    [ $((n % JOBS)) -eq 0 ] && wait
  done; done
  wait
  [ "$n" -gt 0 ] || { echo "No git repository in $dir."; return 0; }
  skipped=$(find "$tmp" -name '*.skip' | wc -l | tr -d ' ')
  local lost=$((n - skipped - $(find "$tmp" -name '*.row' -size +0 | wc -l)))
  if [ $((n - skipped)) -gt 0 ]; then
    { printf '0\t0\tPROJECT\tVERDICT\tLIVE\tAGE\tPENDING\tFEAT\tFIX\tMIGR\tNOTE\n'; cat "$tmp"/*.row; } \
      | sort -t$'\t' -k1,1n -k2,2n -k3,3 | cut -f3- | awk -F'\t' '
        { for (i = 1; i <= NF; i++) { c[NR, i] = $i; if (length($i) > w[i]) w[i] = length($i) }; nf = NF }
        END { for (r = 1; r <= NR; r++) { l = ""
          for (i = 1; i < nf; i++) l = l sprintf("%-" w[i] "s  ", c[r, i]); print l c[r, nf] } }'
    echo
  fi
  echo "$n repositories in $dir, $skipped with no release or deploy history."
  [ "$lost" -eq 0 ] || { echo "$lost repositories failed to report." >&2; return 1; }
}

# Every deploy and rollback marker, and the commit a rollback would restore.
# A deploy that a rollback marker follows is bad, so it is never the target. The
# target is older than the first deploy of the live commit, so a second rollback
# keeps going back.
deploy_history() {
  repo=$1 notes='' base=''
  local rows last_sha='' last_tag='' target='' target_tag='' files
  resolve_base; fetch
  rows=$(g for-each-ref --sort=creatordate \
    --format='%(refname:strip=2)%09%(if)%(*objectname)%(then)%(*objectname)%(else)%(objectname)%(end)%09%(creatordate:unix)' \
    'refs/tags/deploy-[0-9]*' 'refs/tags/rollback-[0-9]*')
  [ -z "$notes" ] || echo "Note: $notes"
  [ -n "$rows" ] || { echo "No deploy tag. Find the last good deploy on the platform."; return 0; }
  IFS=$'\t' read -r last_tag last_sha _ <<<"$(printf '%s\n' "$rows" | tail -n 1)"
  rows=$(printf '%s\n' "$rows" | while IFS=$'\t' read -r t sha at; do
    case $t in rollback-*) state=$(rolled_back_from "$t") ;; *) state= ;; esac
    printf '%s\t%s\t%s\t%s\n' "$t" "$sha" "$at" "$state"
  done | awk -F'\t' -v OFS='\t' -v live="$last_sha" '
    { tag[NR] = $1; sha[NR] = $2; at[NR] = $3; if ($4 != "" && $4 != $2) bad[$4] = 1 }
    END {
      for (first = 1; sha[first] != live; first++) ;
      for (i = first - 1; i >= 1 && !t; i--) if (!(sha[i] in bad)) t = i
      for (i = NR; i >= 1; i--)
        print tag[i], sha[i], at[i], (i == NR ? "live now" : i == t ? "last good" : (sha[i] in bad) ? "rolled back" : "-") }')
  printf '%s\n' "$rows" | sed -n 1,10p | while IFS=$'\t' read -r t sha at state; do
    printf '%-24s  %s  %4s ago  %s\n' "$t" "$(g rev-parse --short "$sha")" "$(age "$at")" "$state"
  done
  IFS=$'\t' read -r target_tag target _ <<<"$(printf '%s\n' "$rows" | awk -F'\t' '$4 == "last good"')"
  echo
  [ -n "$target" ] || { echo "Rollback target: none. No good deploy is older than $last_tag."; return 0; }
  echo "Rollback target: $target_tag ($(g rev-parse --short "$target"))"
  files=$(new_migrations "$target" "$last_sha")
  if [ -n "$files" ]; then
    echo "Migrations a rollback leaves applied:"; printf '%s\n' "$files" | sed 's/^/  /'
  else echo "Migrations a rollback leaves applied: none"; fi
}

all=0 hist=0 live_opt= target= tmp=
while [ $# -gt 0 ]; do
  case $1 in
    --all) all=1 ;;
    --history) hist=1 ;;
    --live) [ $# -ge 2 ] || die "--live needs a ref"; live_opt=$2; shift ;;
    -h|--help) sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) die "unknown option $1" ;;
    *) [ -z "$target" ] || die "give one path"; target=$1 ;;
  esac
  shift
done

[ $((all + hist)) -lt 2 ] || die "use --all or --history, not both"
if [ "$hist" = 1 ]; then
  [ -z "$live_opt" ] || die "--history reads the deploy tags, so it takes no --live"
  target=$(git -C "${target:-.}" rev-parse --show-toplevel 2>/dev/null) || die "not a git repository"
  deploy_history "$target"
elif [ "$all" = 1 ]; then
  [ -z "$live_opt" ] || die "--live works on one repository"
  if [ -z "$target" ]; then
    target=$(common_dir .)
    [ -n "$target" ] || die "not in a git repository, so give a directory"
    target=$(dirname "$(dirname "$target")")
  fi
  [ -d "$target" ] || die "$target is not a directory"
  survey_all "$(cd "$target" && pwd -P)"
else
  target=$(git -C "${target:-.}" rev-parse --show-toplevel 2>/dev/null) || die "not a git repository"
  survey "$target" "$live_opt"
  print_detail
fi
