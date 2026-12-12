#!/usr/bin/env bash
set -euo pipefail

a='br'
b='ain'
c='gr[ae]y[ _-]?matter'
PATTERN="${a}${b}|${c}"

scan_repo() {
	local dir="$1"
	local hits=0
	(
		cd "$dir"
		while IFS= read -r -d '' file; do
			if [ ! -f "$file" ]; then
				continue
			fi
			if [ "$file" = "docs/decisions.tsv" ] || [ "$file" = "docs/proof/pr-a-full-gate-output.txt" ] || [ "$file" = "scripts/tests/verify_no_brain_terms.sh" ] || [ "$file" = "scripts/tests/run_tests_ci.sh" ]; then
				continue
			fi
			while IFS= read -r line; do
				echo "$line"
				hits=$((hits + 1))
			done < <(grep -a -n -i -E "$PATTERN" "$file" || true)
		done < <(git ls-files -z)

		while IFS= read -r path; do
			if [ "$path" = "docs/decisions.tsv" ] || [ "$path" = "scripts/tests/verify_no_brain_terms.sh" ]; then
				continue
			fi
			echo "filename:$path"
			hits=$((hits + 1))
		done < <(git ls-files | grep -i -E "$PATTERN" || true)
		echo "HITS:$hits"
	)
}

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
scan_out="$(scan_repo "$ROOT")"
hits="$(echo "$scan_out" | awk -F: '/^HITS:/ {print $2}')"
echo "$scan_out" | grep -v '^HITS:' || true
if [ "${hits:-0}" -ne 0 ]; then
	echo "${a}${b}-term lint failed ($hits hits)" >&2
	exit 1
fi

self_test() {
	local tmp hits_clean hits_bad scan_out
	tmp="$(mktemp -d)"
	(
		cd "$tmp"
		git init -q
		git config user.email "test@example.com"
		git config user.name "test"
		printf 'ok\n' >clean.txt
		git add clean.txt
		git commit -q -m clean
	)
	scan_out="$(scan_repo "$tmp")"
	hits_clean="$(echo "$scan_out" | awk -F: '/^HITS:/ {print $2}')"
	if [ "${hits_clean:-0}" -ne 0 ]; then
		echo "self-test: clean temp repo should pass" >&2
		rm -rf "$tmp"
		exit 1
	fi
	printf '%s%s\n' "$a" "$b" >"$tmp/bad.txt"
	(
		cd "$tmp"
		git add bad.txt
		git commit -q -m bad
	)
	scan_out="$(scan_repo "$tmp")"
	hits_bad="$(echo "$scan_out" | awk -F: '/^HITS:/ {print $2}')"
	rm -rf "$tmp"
	if [ "${hits_bad:-0}" -eq 0 ]; then
		echo "self-test: temp repo with token should fail" >&2
		exit 1
	fi
}

self_test
echo "${a}${b}-term lint OK (0 hits)"