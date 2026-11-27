#!/usr/bin/env bash
# Point sources.json at the newest Brave Origin nightly:
#   ./update.sh
# or at one given version, older ones included:
#   ./update.sh 1.102.42
# Needs curl and jq. It makes one request; GitHub allows 60 an hour without
# GITHUB_TOKEN set.
#
# Releases are read from the GitHub releases API, which also reports the sha256
# of every file, so nothing is downloaded here. Brave's own feeds trail GitHub:
# versions.brave.com by days, the apt repository by up to a week.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

api_url="https://api.github.com/repos/brave/brave-browser/releases"
want="${1:-}"
old="$(jq -r .version sources.json 2>/dev/null || true)"

api() {
  local -a auth=()
  if [[ -n "${GITHUB_TOKEN:-}" ]]; then
    auth=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
  fi
  if ! curl -sS --fail -H "Accept: application/vnd.github+json" "${auth[@]}" "$1"; then
    echo "update.sh: GitHub API request failed: $1" >&2
    echo "update.sh: a 403 or 429 means rate limited; set GITHUB_TOKEN" >&2
    return 1
  fi
}

# Of the releases given, the highest version that has the amd64 .deb. Only
# nightly releases carry a file of that name, which is also what tells the
# channels apart. A release is listed before its files finish uploading, and
# some nightlies never get this one, so the newest release is not always it.
pick() {
  jq '
    [ .[]
      | (.tag_name | ltrimstr("v")) as $version
      | .assets[]
      | select(.name == "brave-origin-nightly_\($version)_amd64.deb")
      | select((.digest // "") | startswith("sha256:"))
      | { version: $version,
          archives: {
            "x86_64-linux": {
              url: .browser_download_url,
              sha256: (.digest | ltrimstr("sha256:"))
            }
          }
        }
    ]
    | sort_by(.version | split(".") | map(tonumber))
    | last
  '
}

if [[ -n "$want" ]]; then
  release="$(api "${api_url}/tags/v${want}")"
  found="$(jq '[.]' <<<"$release" | pick)"
  if [[ "$found" == null ]]; then
    echo "update.sh: release ${want} has no brave-origin-nightly amd64 .deb" >&2
    exit 1
  fi
else
  # Brave's ten newest releases, all channels together: several nightlies on
  # any working day.
  releases="$(api "${api_url}?per_page=10")"
  found="$(pick <<<"$releases")"
  if [[ "$found" == null ]]; then
    if [[ -z "$old" ]]; then
      echo "update.sh: none of the ten newest releases has a brave-origin-nightly amd64 .deb" >&2
      exit 1
    fi
    # No nightly among them means none newer than the one already here.
    echo "brave-origin-nightly: no nightly among the newest releases, staying at ${old}" >&2
    exit 0
  fi
fi

new="$(jq -r .version <<<"$found")"

if [[ "$new" == "$old" ]]; then
  echo "brave-origin-nightly: already at ${new}" >&2
  exit 0
fi

# A release list that lost its newest entries must not walk the browser back:
# Nix would build the older version without complaint. Asking for a version by
# name is the way to go back on purpose.
if [[ -z "$want" && -n "$old" && "$(printf '%s\n%s\n' "$old" "$new" | sort -V | tail -n 1)" == "$old" ]]; then
  echo "update.sh: refusing to go back from ${old} to ${new}; pass the version to do it anyway" >&2
  exit 1
fi

jq . <<<"$found" >sources.json
echo "brave-origin-nightly: ${old:-none} -> ${new}" >&2
