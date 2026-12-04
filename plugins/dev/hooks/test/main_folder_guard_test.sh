#!/usr/bin/env bash
# Feeds hook-input JSON to main-folder-guard.sh and asserts deny/allow.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GUARD="$HERE/../dev-rules/main-folder-guard.sh"
SBX="$(mktemp -d)"; export CLAUDE_PROJECT_DIR="$SBX"
trap 'rm -rf "$SBX"' EXIT
fail=0
denied() { grep -q '"permissionDecision":"deny"' <<<"$1"; }
run() { printf '%s' "$2" | bash "$GUARD"; }

# 1. Guard is OPT-IN: without config, everything is allowed.
out="$(run Edit "{\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$SBX/src/x.go\"}}")"
if denied "$out"; then echo "FAIL: guard must be opt-in (no config => allow)"; fail=1; else echo "ok  : opt-in -- no config allows"; fi

printf '%s' '{"main_folder_guard": true}' > "$SBX/.dev-rules.json"

# 2. Enabled: Edit/Write in the main working tree is DENIED, and the deny
# message must state it is NOT RECOMMENDED for an agent and tell the agent
# to ASK THE USER (clone flow vs disabling the guard).
out="$(run Edit "{\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$SBX/src/x.go\"}}")"
if denied "$out"; then echo "ok  : main-tree edit denied"; else echo "FAIL: main-tree edit should be denied"; fail=1; fi
if grep -qi 'not recommended' <<<"$out" && grep -qi 'ask the user' <<<"$out" && grep -q 'main_folder_guard' <<<"$out"; then
  echo "ok  : edit deny says not-recommended, questions the user, offers disable"
else
  echo "FAIL: edit deny must say not-recommended, ask the user, and mention main_folder_guard disable"; fail=1
fi
# The deny must also prescribe the clone NAMING rule: issue-<n> when there is
# a related issue, a session/task-derived name when there is none.
if grep -q 'issue-<n>' <<<"$out" && grep -qi 'no related issue' <<<"$out"; then
  echo "ok  : edit deny prescribes clone naming (issue vs session)"
else
  echo "FAIL: edit deny must prescribe issue-<n> naming and the no-issue session fallback"; fail=1
fi
out="$(run Write "{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$SBX/README.md\"}}")"
if denied "$out"; then echo "ok  : main-tree write denied (docs too)"; else echo "FAIL: main-tree write should be denied"; fail=1; fi

# 3. Targets inside .solvers/ clones are ALLOWED.
out="$(run Edit "{\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$SBX/.solvers/issue-9/src/x.go\"}}")"
if denied "$out"; then echo "FAIL: .solvers edit must be allowed"; fail=1; else echo "ok  : .solvers edit allowed"; fi

# 4. Control files live in the clone: a root .dev-rules/ sentinel is denied
# (only the .off kill switch stays writable); .claude/ and paths outside the
# project stay writable.
out="$(run Write "{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$SBX/.dev-rules/.mode-feature\"}}")"
if denied "$out" && grep -q '.solvers/<name>/.dev-rules/' <<<"$out"; then echo "ok  : root .dev-rules sentinel denied, points at the clone"; else echo "FAIL: root .dev-rules sentinel must be denied: $out"; fail=1; fi
out="$(run Write "{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$SBX/.dev-rules/.off\"}}")"
if denied "$out"; then echo "FAIL: .dev-rules/.off must stay writable"; fail=1; else echo "ok  : .dev-rules/.off writable"; fi
out="$(run Write "{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$SBX/.claude/settings.json\"}}")"
if denied "$out"; then echo "FAIL: .claude must be writable"; fail=1; else echo "ok  : .claude writable"; fi
out="$(run Write '{"tool_name":"Write","tool_input":{"file_path":"/tmp/scratch/x.txt"}}')"
if denied "$out"; then echo "FAIL: outside-project write must be allowed"; fail=1; else echo "ok  : outside-project write allowed"; fi

# 5. Reads are never blocked.
out="$(run Read "{\"tool_name\":\"Read\",\"tool_input\":{\"file_path\":\"$SBX/src/x.go\"}}")"
if denied "$out"; then echo "FAIL: reads must be allowed"; fail=1; else echo "ok  : reads allowed"; fi

# 6. Bare mutating VCS command in the main folder is DENIED...
out="$(run Bash '{"tool_name":"Bash","tool_input":{"command":"git commit -m x"}}')"
if denied "$out"; then echo "ok  : bare git commit denied"; else echo "FAIL: bare git commit should be denied"; fail=1; fi
if grep -qi 'not recommended' <<<"$out" && grep -qi 'ask the user' <<<"$out"; then
  echo "ok  : vcs deny says not-recommended and questions the user"
else
  echo "FAIL: vcs deny must say not-recommended and ask the user"; fail=1
fi
out="$(run Bash '{"tool_name":"Bash","tool_input":{"command":"git add -A && git push"}}')"
if denied "$out"; then echo "ok  : bare git push denied"; else echo "FAIL: bare git push should be denied"; fail=1; fi
# ...but the same command targeting a .solvers clone is ALLOWED.
out="$(run Bash '{"tool_name":"Bash","tool_input":{"command":"git -C .solvers/issue-9 commit -m x"}}')"
if denied "$out"; then echo "FAIL: git -C .solvers commit must be allowed"; fail=1; else echo "ok  : git -C .solvers commit allowed"; fi
out="$(run Bash '{"tool_name":"Bash","tool_input":{"command":"cd .solvers/issue-9 && git commit -m x"}}')"
if denied "$out"; then echo "FAIL: cd .solvers && git commit must be allowed"; fail=1; else echo "ok  : cd .solvers && git commit allowed"; fi

# 7. Read-only VCS and clone setup stay allowed in the main folder.
out="$(run Bash '{"tool_name":"Bash","tool_input":{"command":"git status && git log --oneline -3"}}')"
if denied "$out"; then echo "FAIL: read-only git must be allowed"; fail=1; else echo "ok  : read-only git allowed"; fi
out="$(run Bash '{"tool_name":"Bash","tool_input":{"command":"git clone git@example.com:o/r.git .solvers/issue-9"}}')"
if denied "$out"; then echo "FAIL: git clone into .solvers must be allowed"; fail=1; else echo "ok  : git clone into .solvers allowed"; fi

# 7b. A workspace is a CLONE with its own .git, never a worktree: a worktree
# registers its branch in the main .git and breaks checkouts there.
out="$(run Bash '{"tool_name":"Bash","tool_input":{"command":"git worktree add .solvers/issue-9 -b issue-9"}}')"
if denied "$out" && grep -q 'git clone' <<<"$out"; then echo "ok  : git worktree add denied, points at git clone"; else echo "FAIL: git worktree add must be denied and recommend git clone"; fail=1; fi

# 7c. No deny message ever recommends a worktree.
out="$(run Edit "{\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$SBX/src/x.go\"}}")"
out2="$(run Bash '{"tool_name":"Bash","tool_input":{"command":"git commit -m x"}}')"
if grep -q "worktree add" <<<"$out$out2" || ! grep -q 'git clone' <<<"$out" || ! grep -q 'git clone' <<<"$out2"; then
  echo "FAIL: deny messages must recommend git clone, never worktree"; fail=1
else echo "ok  : deny messages recommend git clone only"; fi

# 7d. Bash writes into the main working tree are denied like Edit/Write.
bash_case() { # expect command label
  local o; o="$(run Bash "$(jq -nc --arg c "$2" '{tool_name:"Bash",tool_input:{command:$c}}')")"
  if [ "$1" = deny ]; then
    if denied "$o"; then echo "ok  : bash write denied: $2"; else echo "FAIL: bash write must be denied: $2"; fail=1; fi
  else
    if denied "$o"; then echo "FAIL: bash command must be allowed: $2 -> $o"; fail=1; else echo "ok  : bash allowed: $2"; fi
  fi
}
bash_case deny  'echo x > notes.md'
bash_case deny  'mkdir build'
bash_case deny  'touch src/new.go'
bash_case deny  'cp a.txt src/b.txt'
bash_case deny  "printf x | tee $SBX/abs.txt"
bash_case deny  'sed -i s/a/b/ README.md'
bash_case deny  'touch .dev-rules/.mode-feature'
bash_case deny  'echo x > notes.md; git -C .solvers/issue-9 status'
bash_case deny  'cd .solvers/issue-9 && echo x > ../../notes.md'
bash_case allow 'touch .dev-rules/.off'
bash_case allow 'echo x > /tmp/out.txt'
bash_case allow 'ls > /dev/null 2>&1'
bash_case allow 'cd .solvers/issue-9 && echo x > a.txt'
bash_case allow 'echo x > .solvers/issue-9/a.txt'
bash_case allow 'mkdir -p .solvers/issue-9/.dev-rules && touch .solvers/issue-9/.dev-rules/.mode-feature'
bash_case allow 'touch .claude/x'
bash_case allow 'echo x >> .git/info/exclude'
bash_case allow 'cat README.md | grep x'

# 8. Malformed stdin: clean allow.
printf '%s' 'not-json' | bash "$GUARD" >/dev/null 2>&1; rc=$?
if [ "$rc" = 0 ]; then echo "ok  : malformed stdin exits 0"; else echo "FAIL: malformed stdin exit $rc"; fail=1; fi

exit $fail
