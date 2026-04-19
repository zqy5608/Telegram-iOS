#!/usr/bin/env python3

import argparse
import re
import subprocess
import sys
from typing import Iterable


FORBIDDEN_FILE_PATTERNS = [
    re.compile(r"(^|/)\.env($|[.])"),
    re.compile(r"\.p12$", re.IGNORECASE),
    re.compile(r"\.mobileprovision$", re.IGNORECASE),
    re.compile(r"\.provisionprofile$", re.IGNORECASE),
    re.compile(r"\.cer$", re.IGNORECASE),
    re.compile(r"\.pem$", re.IGNORECASE),
    re.compile(r"\.key$", re.IGNORECASE),
    re.compile(r"\.p8$", re.IGNORECASE),
    re.compile(r"(^|/)(id_rsa|id_ed25519)$"),
]

FORBIDDEN_LINE_PATTERNS = [
    (
        "Concrete api_id value",
        re.compile(r"\bapi_id\b.{0,40}[:=]\s*[\"']?[0-9]{1,}[\"']?", re.IGNORECASE),
    ),
    (
        "Concrete api_hash value",
        re.compile(r"\bapi_hash\b.{0,40}[:=]\s*[\"']?[0-9a-f]{16,}[\"']?", re.IGNORECASE),
    ),
    (
        "Private key material",
        re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----"),
    ),
    (
        "Certificate material",
        re.compile(r"-----BEGIN CERTIFICATE-----"),
    ),
    (
        "Credential-like assignment",
        re.compile(
            r"\b(auth_token|access_token|refresh_token|api_token|client_secret|private_key|password|passwd)\b"
            r".{0,40}[:=]\s*[\"'][^\"']{6,}[\"']",
            re.IGNORECASE,
        ),
    ),
]


def run_git(*args: str) -> str:
    result = subprocess.run(
        ["git", *args],
        check=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    return result.stdout


def added_lines_from_patch(patch: str) -> list[str]:
    lines = []
    for line in patch.splitlines():
        if line.startswith("+++") or not line.startswith("+"):
            continue
        lines.append(line[1:])
    return lines


def matching_files(paths: Iterable[str]) -> list[str]:
    matches = []
    for path in paths:
        stripped = path.strip()
        if not stripped:
            continue
        for pattern in FORBIDDEN_FILE_PATTERNS:
            if pattern.search(stripped):
                matches.append(stripped)
                break
    return matches


def matching_lines(lines: Iterable[str]) -> list[tuple[str, str]]:
    matches = []
    for line in lines:
        if "re.compile(" in line:
            continue
        for label, pattern in FORBIDDEN_LINE_PATTERNS:
            if pattern.search(line):
                matches.append((label, line))
                break
    return matches


def print_failure(file_matches: list[str], line_matches: list[tuple[str, str]]) -> int:
    print("Blocked: credential-like content is being committed or pushed.", file=sys.stderr)
    print("Keep credentials local and out of git history, including api_id/api_hash.", file=sys.stderr)
    print("Recommended location for local Telegram credentials: build-input/local-development-configuration.json", file=sys.stderr)

    if file_matches:
        print("", file=sys.stderr)
        print("Blocked files:", file=sys.stderr)
        for path in file_matches[:20]:
            print(f"  - {path}", file=sys.stderr)

    if line_matches:
        print("", file=sys.stderr)
        print("Blocked added lines:", file=sys.stderr)
        for label, line in line_matches[:20]:
            print(f"  - {label}: {line.strip()}", file=sys.stderr)

    return 1


def main() -> int:
    parser = argparse.ArgumentParser()
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--cached", action="store_true", help="Scan staged changes.")
    mode.add_argument("--range", dest="diff_range", help="Scan a git diff range.")
    mode.add_argument("--commits", nargs="+", help="Scan a git commit set via git log -p.")
    mode.add_argument("--patch-stdin", action="store_true", help="Scan a diff patch from stdin.")
    args = parser.parse_args()

    file_paths: list[str] = []
    if args.cached:
        patch = run_git("diff", "--cached", "--no-color", "--unified=0")
        file_paths = run_git("diff", "--cached", "--name-only", "--diff-filter=ACMR").splitlines()
    elif args.diff_range:
        patch = run_git("diff", "--no-color", "--unified=0", args.diff_range)
        file_paths = run_git("diff", "--name-only", "--diff-filter=ACMR", args.diff_range).splitlines()
    elif args.commits:
        patch = run_git("log", "-p", "--no-color", "--format=", *args.commits)
        file_paths = run_git("log", "--name-only", "--diff-filter=ACMR", "--format=", *args.commits).splitlines()
    else:
        patch = sys.stdin.read()

    file_matches = matching_files(file_paths)
    line_matches = matching_lines(added_lines_from_patch(patch))

    if file_matches or line_matches:
        return print_failure(file_matches, line_matches)
    return 0


if __name__ == "__main__":
    sys.exit(main())
