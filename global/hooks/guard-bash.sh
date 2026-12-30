#!/usr/bin/env bash
# Claude Code PreToolUse フック（ユーザー全体用）: 危険な Bash コマンドを実行前に止める。
# 権限ルール（settings.json）はコマンドの先頭しか見ないため、
# && や | でつないだ途中に紛れた危険な操作をここで正規表現で検出する。
# あわせて、main / develop への直接の push・commit を止める（ブランチ運用の保護）。
# PR のマージも止める。例外は、向き先が batch/（まとめ用ブランチ）で条件を満たす PR だけ（batch_merge_gate）。
# push / PR 作成の前には、GitHub 側の保護が有効かを check-remote-protection.sh で確かめる。
#
# 入力: stdin に {"tool_input":{"command":"..."},"cwd":"..."} 形式の JSON
# 出力: 止めるときは permissionDecision=deny の JSON を出力する
#
# ルールを足すときは check / check_del の行を足し、
# ~/.claude/skills/safety-rules/scripts/test-guard.sh にテストを足すこと。

set -euo pipefail

input="$(cat)"
cmd="$(jq -r '.tool_input.command // ""' <<<"$input")"
raw_cmd="$cmd"
cwd="$(jq -r '.cwd // ""' <<<"$input")"
[ -d "$cwd" ] || cwd="$PWD"

# 判定の前にコマンドを正規化する（すり抜けへの備え。docs/design.md の 6.11）
#   flat: 引用符・バックスラッシュとコマンドのパスを取り除く  "gh" / g''h / /usr/bin/gh → gh
#   cmd : さらに git の全体オプションを取り除く  git -C dir / -c x=y / --no-pager push → git push
#   （引用符で囲んだ空白入りの値 git -C "a b" は、先に 1 語にまとめてから取り除く）
flat="$(printf '%s' "$cmd" \
  | sed -E -e "s/(-[Cc]|--(git-dir|work-tree|namespace|config-env))([[:space:]]+|=)?\"[^\"]*\"/\1\3Q/g" \
           -e "s/(-[Cc]|--(git-dir|work-tree|namespace|config-env))([[:space:]]+|=)?'[^']*'/\1\3Q/g" \
  | tr -d "\"'\\\\" \
  | sed -E 's#(^|[;&|(`[:space:]])[^[:space:];&|(`]*/(gh|git)([[:space:];&|)`]|$)#\1\2\3#g')"
cmd="$(printf '%s' "$flat" | sed -E -e ':a' \
  -e 's/(^|[;&|(`[:space:]])git[[:space:]]+(-[Cc][[:space:]]*[^[:space:];&|]+|--(git-dir|work-tree|namespace|config-env)([[:space:]]+|=)[^[:space:];&|]+|--[a-z-]+(=[^[:space:];&|]*)?|-[pP])([[:space:]]|$)/\1git\6/' \
  -e 'ta')"

FOLDER_MSG='フォルダや複数ファイルの削除はユーザーが行う。消す候補ごとに、ファイル数・サイズ・git で管理しているか・コミットしていない変更があるかを示し、削除コマンドをユーザーに渡すこと'

deny() {
  jq -n --arg r "安全フックによりブロック: $1" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $r
    }
  }'
  exit 0
}

# 止めずに、ユーザーに確認を出す（理由を表示する）
ask() {
  jq -n --arg r "安全フックからの確認: $1" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "ask",
      permissionDecisionReason: $r
    }
  }'
  exit 0
}

has() { printf '%s' "$cmd" | grep -Eq -- "$1"; }
check() { if has "$1"; then deny "$2"; fi; }
check_del() { if has "$1"; then deny "$2。$FOLDER_MSG"; fi; }

# ---- 権限昇格・システム ----
check '(^|[;&|(`[:space:]])(sudo|su|doas)([[:space:]]|$)' '権限昇格（sudo / su / doas）は禁止'
check '(^|[;&|(`[:space:]])(mkfs(\.[a-z0-9]+)?|fdisk|parted|wipefs)([[:space:]]|$)' 'ディスク操作は禁止'
check '(^|[;&|(`[:space:]])dd[[:space:]].*of=/dev/' 'デバイスへの dd 書き込みは禁止'
check '>[[:space:]]*/dev/(sd|nvme|hd|mmcblk)' 'デバイスへの直接書き込みは禁止'
check ':\(\)[[:space:]]*\{' 'fork 爆弾は禁止'
check 'chmod[[:space:]]+(-[a-zA-Z]+[[:space:]]+)*0?777' 'chmod 777 は禁止'
check '(^|[;&|(`[:space:]])(shutdown|reboot|poweroff|halt)([[:space:]]|$)' '電源操作は禁止'
check 'systemctl[[:space:]]+([^;&|]*[[:space:]])?(reboot|poweroff|halt|suspend|hibernate)([[:space:]]|$)' 'systemctl による電源操作は禁止'
check '(curl|wget)[^|]*\|[[:space:]]*(sudo[[:space:]]+)?(ba|z|fi|da)?sh([[:space:]]|$)' 'ダウンロードしたスクリプトの即実行は禁止'

# ---- 削除（ファイルを 1 つずつ確認して消す。フォルダはユーザーが消す） ----
check_del '(^|[;&|(`[:space:]])rm[[:space:]]([^;&|]*[[:space:]])?(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)([[:space:]]|$)' '再帰的な削除（rm -r / -rf）は禁止'
check_del '(^|[;&|(`[:space:]])rm[[:space:]][^;&|]*[*?]' 'ワイルドカードを使った rm は禁止（1 ファイルずつ確認できないため）'
check_del '(^|[;&|(`[:space:]])rmdir([[:space:]]|$)' 'rmdir は禁止'
check_del '(^|[;&|(`[:space:]])find[[:space:]][^;&|]*(-delete|-exec(dir)?[[:space:]]+(rm|shred|unlink|rmdir))' 'find による一括削除は禁止'
check_del 'xargs[[:space:]]+([^;&|]*[[:space:]])?(rm|shred|unlink|rmdir)([[:space:]]|$)' 'xargs による一括削除は禁止'
check_del '(^|[;&|(`[:space:]])(gio[[:space:]]+(trash|remove)|trash|trash-put|trash-empty|trash-rm|shred|unlink)([[:space:]]|$)' 'ゴミ箱に入れる・完全に消すコマンドは禁止'
check_del 'git[[:space:]]+rm[[:space:]]([^;&|]*[[:space:]])?(-[a-zA-Z]*[rRf][a-zA-Z]*|--force)([[:space:]]|$)' 'git rm -r / -f は禁止'

# ---- git の破壊的な操作 ----
check 'git[[:space:]]+push([[:space:]][^;&|]*)?[[:space:]](--force(-with-lease)?(=[^[:space:]]*)?|-[a-zA-Z]*f[a-zA-Z]*|\+[^[:space:]]+)([[:space:]]|$)' '強制 push は禁止'
check 'git[[:space:]]+reset([[:space:]][^;&|]*)?[[:space:]]--hard' 'git reset --hard は禁止'
check 'git[[:space:]]+clean([[:space:]]|$)' 'git clean は禁止'
check 'git[[:space:]]+branch[[:space:]]([^;&|]*[[:space:]])?(-[a-zA-Z]*D[a-zA-Z]*([[:space:]]|$)|--delete[[:space:]]+([^;&|]*[[:space:]])?(--force|-f)([[:space:]]|$)|(--force|-f)[[:space:]]+([^;&|]*[[:space:]])?(--delete|-d)([[:space:]]|$))' 'git branch -D（強制削除）は禁止'
check 'git[[:space:]]+checkout[[:space:]]+(--[[:space:]]+)?\.(/)?([[:space:]]|$)' 'git checkout .（作業中の変更をすべて捨てる）は禁止'
check 'git[[:space:]]+checkout[[:space:]]([^;&|]*[[:space:]])?(-f|--force)([[:space:]]|$)' 'git checkout -f（作業中の変更を捨てる）は禁止'
check 'git[[:space:]][^;&|]*--no-verify' '--no-verify（git のフックを飛ばす）は禁止'
check 'git[[:space:]]+commit[[:space:]]([^;&|]*[[:space:]])?-n([[:space:]]|$)' 'git commit -n（git のフックを飛ばす）は禁止'

# git restore .（--staged だけなら取り消しではないので許可）
if has 'git[[:space:]]+restore[[:space:]]([^;&|]*[[:space:]])?\.(/)?([[:space:]]|$)'; then
  if ! has 'git[[:space:]]+restore[[:space:]][^;&|]*(--staged|-S)([[:space:]]|$)' \
     || has 'git[[:space:]]+restore[[:space:]][^;&|]*(--worktree|-W)([[:space:]]|$)'; then
    deny 'git restore .（作業中の変更をすべて捨てる）は禁止'
  fi
fi

# git のフックの場所（core.hooksPath）は .githooks 以外にさせない（git -c で渡すものも見るため、flat で調べる）
if printf '%s' "$flat" | grep -Eqi -- 'core\.hookspath'; then
  if ! printf '%s' "$flat" | grep -Eq -- '^git[[:space:]]+config[[:space:]]+(--local[[:space:]]+)?core\.hooksPath[[:space:]]+\.githooks[[:space:]]*$'; then
    deny 'core.hooksPath の変更は禁止（設定できるのは git config core.hooksPath .githooks だけ）'
  fi
fi

# ---- GitHub ----
# gh pr merge は、下の batch_merge_gate で判断する（向き先が batch/ で条件を満たす PR だけ通し、ほかは止める）
check '(^|[;&|(`[:space:]])gh[[:space:]]+repo[[:space:]]+(delete|edit)' 'リポジトリの削除・設定変更（公開範囲など）は禁止'
check '(^|[;&|(`[:space:]])gh[[:space:]]+api[[:space:]][^;&|]*(rulesets|protection)' 'ブランチ保護の設定変更はユーザーが行う'
check '(^|[;&|(`[:space:]])gh[[:space:]]+ruleset([[:space:]]|$)' 'ブランチ保護（ruleset）の操作はユーザーが行う'
check '(^|[;&|(`[:space:]])gh[[:space:]]+auth[[:space:]]+(token|login|logout|refresh|switch|setup-git)([^[:alnum:]_-]|$)' 'gh のログイン情報の表示・変更は禁止'
check '(^|[;&|(`[:space:]])gh[[:space:]]+auth[[:space:]]+status([[:space:]][^;&|]*)?[[:space:]](--show-token|-[a-zA-Z]*t[a-zA-Z]*)([^[:alnum:]_-]|$)' 'gh のトークンの表示（gh auth status --show-token）は禁止'
check 'git[[:space:]]+credential([^[:alnum:]_]|$)' 'git の認証情報の読み出し（git credential）は禁止'
check '(^|[;&|(`[:space:]])gh[[:space:]]+alias[[:space:]]+(set|import)([^[:alnum:]_-]|$)' 'gh の別名の登録は禁止（別名で安全ルールを逃れられるため）'
check '(^|[;&|(`[:space:]])gh[[:space:]]+(extension|extensions|ext)[[:space:]]+(install|upgrade|exec|create)([^[:alnum:]_-]|$)' 'gh の拡張機能の導入・実行は禁止'
check '(^|[;&|(`[:space:]])gh[[:space:]]+(secret|variable)([^[:alnum:]_-]|$)' 'GitHub の Secrets / Variables の操作は禁止'
check '(^|[;&|(`[:space:]])gh[[:space:]]+release[[:space:]]+(create|delete|delete-asset|edit|upload)([^[:alnum:]_-]|$)' 'リリースの作成・変更・削除はユーザーが行う'
check '(^|[;&|(`[:space:]])gh[[:space:]]+workflow[[:space:]]+(run|enable|disable)([^[:alnum:]_-]|$)' 'ワークフローの実行・有効化・無効化はユーザーが行う'
check '(^|[;&|(`[:space:]])gh[[:space:]]+repo[[:space:]]+set-default' 'gh の既定のリポジトリの変更は禁止'
# gh -R owner/repo のような前置きのオプションがあっても止める。本文の中の「delete-last」（-- なし）には当たらない
check '(^|[;&|(`[:space:]])gh[[:space:]]+([^;&|]*[[:space:]])?(issue|pr)[[:space:]]+comment([[:space:]][^;&|]*)?[[:space:]]--delete-last([^[:alnum:]_-]|$)' 'コメントの削除（gh issue / pr comment --delete-last）は禁止（消したコメントは戻せないため）'
check 'git[[:space:]]+remote[[:space:]]+(add|set-url|rename)([[:space:]]|$)' 'push 先（リモート）の追加・変更はユーザーが行う'
check 'git[[:space:]]+config[[:space:]][^;&|]*(credential|[Ii]nstead[Oo]f|remote\.[^[:space:]]+\.(push)?url)' 'git の認証情報・push 先の URL の設定は禁止'
# git -c / --config-env で渡す設定は、正規化で消える前の flat で調べる
if printf '%s' "$flat" | grep -Eqi -- 'git[[:space:]]+([^;&|]*[[:space:]])?(-c|--config-env)([[:space:]]+|=)?[^[:space:];&|]*(credential|insteadof|\.(push)?url=)'; then
  deny 'git -c での認証情報・push 先の URL の指定は禁止'
fi
check '(^|[;&|(`[:space:]])([^[:space:];&|(`]*/)?secret-tool[[:space:]]+(lookup|search|store|clear|lock|unlock)([^[:alnum:]_-]|$)' 'キーリングの秘密の読み書き（secret-tool）はユーザーが行う'
check '(^|[;&|(`[:space:]])(GH_CONFIG_DIR|GH_TOKEN|GITHUB_TOKEN|GH_ENTERPRISE_TOKEN|GITHUB_ENTERPRISE_TOKEN)=' 'gh を別のログインやトークンで動かす指定は禁止'
check '(^|[;&|(`[:space:]])((ba|z|da)?sh|source|exec|\.)[[:space:]]+([^;&|]*[[:space:]])?[^[:space:];&|]*(github-setup|protect-existing-repos)\.sh' 'GitHub のセットアップスクリプトはユーザーが自分のターミナルで実行する'
check '(^|[;&|(`])[[:space:]]*[^[:space:];&|]*(github-setup|protect-existing-repos)\.sh' 'GitHub のセットアップスクリプトはユーザーが自分のターミナルで実行する'

# gh api の書き込み（GET / HEAD 以外）。-f / -F / --input で値を渡すと、gh は自動で POST にする
api_seg="$(printf '%s' "$cmd" | grep -Eo '(^|[;&|(`[:space:]])gh[[:space:]]+api([[:space:]][^;&|]*)?' || true)"
if [ -n "$api_seg" ]; then
  methods="$(printf '%s' "$api_seg" | grep -Eo -- '(-X|--method)([[:space:]]+|=)?[A-Za-z]+' | sed -E 's/^(-X|--method)([[:space:]]+|=)?//' | tr '[:lower:]' '[:upper:]' || true)"
  if printf '%s\n' "$methods" | grep -Evq '^(GET|HEAD|)$'; then
    deny 'gh api の書き込み（GET 以外）は禁止'
  fi
  if [ -z "$methods" ] && printf '%s' "$api_seg" | grep -Eq -- '[[:space:]](-[fF]|--field|--raw-field|--input)([[:space:]=]|[^[:space:]]|$)'; then
    deny 'gh api の書き込み（-f / -F / --input で値を渡すと POST になる）は禁止。読み取りなら -X GET を付ける'
  fi
fi

# ---- gh pr merge：まとめ用ブランチ（batch/〜）向けの PR だけ、条件を満たせば Claude がマージしてよい ----
# 並行する作業の小さな PR を batch/〜 に集め、batch/〜 → develop の PR だけをユーザーがマージする運用のため。
# 次をすべて満たすときだけ通す。1 つでも満たさない・確かめられないときは止める（develop・main 向けは必ず止める）
#   1. 形が「gh pr merge <番号> (--squash|--merge|--rebase) [--delete-branch] --match-head-commit <40 桁の SHA>」だけ
#      （ほかのコマンドとつながない。--admin・--auto・-R などのオプションは付けない）
#   2. gh pr view <番号> --json で読んだ向き先（baseRefName）が batch/ で始まる
#   3. 元は同じリポジトリの作業ブランチ（feature/・fix/・docs/）。開いていて、下書きでない
#   4. PR の先頭のコミットが指定の SHA と同じ（確かめたあとの push を取り込まない）
#   5. CI の結果（statusCheckRollup）が 1 つ以上あり、全部が完了・成功（skipped と neutral は可。成功が 1 つ以上）
# 「レビューで直すべき指摘が 0」は、フックでは確かめられないので CLAUDE.md のルールで守る。
BATCH_MERGE_MSG='PR のマージはユーザーが行う。Claude がマージできるのは、向き先が batch/ で始まり、CI がすべて成功した作業ブランチの PR だけ（develop・main 向けはユーザーがマージする）'
batch_merge_gate() {
  local re='^[[:blank:]]*gh[[:blank:]]+pr[[:blank:]]+merge[[:blank:]]+([0-9]+)[[:blank:]]+--(squash|merge|rebase)([[:blank:]]+--delete-branch)?[[:blank:]]+--match-head-commit[[:blank:]]+([0-9a-f]{40})[[:blank:]]*$'
  local n sha pr reason
  [[ "$raw_cmd" =~ $re ]] \
    || deny "gh pr merge は「gh pr merge <番号> --squash [--delete-branch] --match-head-commit <40 桁の SHA>」の形だけ使える（--merge・--rebase も可。ほかのコマンドとつながない。--admin・--auto・-R は使わない）。$BATCH_MERGE_MSG"
  n="${BASH_REMATCH[1]}"
  sha="${BASH_REMATCH[4]}"
  pr="$(cd "$cwd" && timeout 8 gh pr view "$n" --json baseRefName,headRefName,headRefOid,state,isDraft,isCrossRepository,statusCheckRollup 2>/dev/null)" \
    || deny "PR #$n の向き先と CI の結果を GitHub から読めないため止めた。$BATCH_MERGE_MSG"
  reason="$(jq -r --arg sha "$sha" '
    def ok_check:
      if (.__typename // "") == "StatusContext" then (.state // "") == "SUCCESS"
      else (.status // "") == "COMPLETED" and ((.conclusion // "") | IN("SUCCESS", "SKIPPED", "NEUTRAL")) end;
    def success_check:
      if (.__typename // "") == "StatusContext" then (.state // "") == "SUCCESS" else (.conclusion // "") == "SUCCESS" end;
    (.statusCheckRollup // []) as $c
    | if ((.baseRefName // "") | type) != "string" or (.baseRefName // "") == "" then "向き先が読めない"
      elif (.baseRefName | startswith("batch/") | not) then "向き先が batch/ ではない（\(.baseRefName)）"
      elif .state != "OPEN" then "PR が開いていない"
      elif .isDraft then "PR が下書き"
      elif ((.headRefName // "") | test("^(feature|fix|docs)/") | not) then "元のブランチが feature/・fix/・docs/ ではない（\(.headRefName // "")）"
      elif .isCrossRepository != false then "ほかのリポジトリ（フォーク）からの PR"
      elif .headRefOid != $sha then "PR の先頭のコミットが指定の SHA と違う（先頭は \(.headRefOid)）"
      elif ($c | length) == 0 then "CI の結果がない"
      elif any($c[]; ok_check | not) then "CI がまだ終わっていないか、成功していない"
      elif any($c[]; success_check) | not then "成功した CI がない"
      else "" end' <<<"$pr" 2>/dev/null)" || deny "PR #$n の情報が読めないため止めた。$BATCH_MERGE_MSG"
  [ -z "$reason" ] || deny "PR #$n はマージできない：$reason。$BATCH_MERGE_MSG"
}

if has '(^|[;&|(`[:space:]])gh[[:space:]]+pr[[:space:]]+merge'; then
  batch_merge_gate
fi

# ---- 秘密情報 ----
check '(cat|less|more|head|tail|bat|grep|cp|scp|curl|source|base64|xxd)[[:space:]].*\.env([[:space:]]|$|\.[a-z]+)' '.env の読み取り・送信は禁止'
check '(cat|less|more|head|tail|bat|grep|cp|scp|curl|base64|xxd|tar|zip)[[:space:]][^;&|]*(\.ssh/|\.gnupg/|\.aws/|\.azure/|\.kube/|\.git-credentials|\.config/gh/|\.claude/\.credentials|\.npmrc|\.pypirc|\.docker/config|\.local/share/keyrings)' '認証情報の読み取りは禁止'
check '(~|\$HOME)/\.ssh|/\.ssh/id_' 'SSH 鍵へのアクセスは禁止'

# ---- ブランチ運用: main / develop には直接 push・commit・取り込みをしない ----
PROTECT_MSG='main / develop には直接変更しない。develop から作業ブランチ（feature/〜, fix/〜, docs/〜）を切り、develop への PR を作ること。マージはユーザーが行う（Claude がマージしてよいのは、条件を満たす batch/ 向けの PR だけ）'

check 'git[[:space:]]+push[[:space:]]([^;&|]*)([[:space:]:]|refs/heads/)(main|develop)([[:space:]]|$)' "main / develop への push は禁止。$PROTECT_MSG"

# remote が 1 つもないリポジトリ（GitHub に上げない学習用など）では、main / develop への
# commit と取り込み（merge / cherry-pick / revert / am / rebase）を許す。push は許さない。
# git remote が失敗したときと、コマンドが別のリポジトリを指しうる形（--git-dir / --work-tree / GIT_DIR など、
# bash -c / eval / xargs / find -exec の中の git）では、対象を確かめられないので例外にしない（今までどおり止める）
OPAQUE_TARGET_RE='--git-dir|--work-tree|GIT_(DIR|WORK_TREE|COMMON_DIR)=|(^|[;&|(`])[[:space:]]*([^;&|]*[[:space:]/])?((ba|z|da|fi)?sh[[:space:]]+([^;&|]*[[:space:]])?-[a-z]*c|xargs)[[:space:]]|(^|[;&|(`])[[:space:]]*eval[[:space:]]|-exec(dir)?[[:space:]]'
no_remote() { # no_remote <フォルダ>
  local out
  if printf '%s' "$flat" | grep -Eq -- "$OPAQUE_TARGET_RE"; then return 1; fi
  out="$(git -C "$1" remote 2>/dev/null)" || return 1
  [ -z "$out" ]
}

branch=""
if git -C "$cwd" rev-parse --git-dir >/dev/null 2>&1; then
  branch="$(git -C "$cwd" symbolic-ref --short -q HEAD 2>/dev/null || true)"
fi
if [ "$branch" = "main" ] || [ "$branch" = "develop" ]; then
  if has 'git[[:space:]]+push([[:space:]]|$)'; then
    deny "いま $branch ブランチにいるため push は禁止。$PROTECT_MSG"
  fi
  if ! no_remote "$cwd"; then
    if has 'git[[:space:]]+(merge|cherry-pick|revert|am|rebase)([[:space:]]|$)'; then
      deny "いま $branch ブランチにいるため、merge / cherry-pick / revert / am / rebase は禁止。$PROTECT_MSG"
    fi
    # コミットが 1 つもないリポジトリの最初のコミットだけは許可（develop を作るため）
    if has 'git[[:space:]]+commit([[:space:]]|$)' && git -C "$cwd" rev-parse --verify -q HEAD >/dev/null 2>&1; then
      deny "いま $branch ブランチにいるため commit は禁止。$PROTECT_MSG"
    fi
  fi
fi

# git -C <パス> や cd <パス> で指した先が main / develop の場合も止める（cwd だけを見るとすり抜けるため）。
#   生のコマンドを引用符を解きながら語に分け、cd で移った先と git -C / --git-dir の先を追う。
#   パスが存在しない・ブランチが読めない・~ や $ が入っていて解けないときは止める（安全側）。
SEP=$'\x1f'
tokenize() { # tokenize <コマンド> → TOK（区切り ; & | 改行 ( ) ` は SEP）
  # バイト単位で読む（区切りや引用符はすべて ASCII なので、UTF-8 の文字を壊さない。文字単位より速い）
  local LC_ALL=C
  local s="$1" i c q="" w="" inw=0 n
  n=${#s}
  TOK=()
  for ((i = 0; i < n; i++)); do
    c="${s:i:1}"
    if [ "$q" = "'" ]; then
      if [ "$c" = "'" ]; then q=""; else w+="$c"; fi
      continue
    fi
    if [ "$q" = '"' ]; then
      if [ "$c" = '"' ]; then q=""
      elif [ "$c" = '\' ] && [ $((i + 1)) -lt "$n" ]; then i=$((i + 1)); w+="${s:i:1}"
      else w+="$c"; fi
      continue
    fi
    case "$c" in
      "'" | '"') q="$c"; inw=1 ;;
      '\')
        i=$((i + 1))
        if [ "${s:i:1}" != $'\n' ]; then w+="${s:i:1}"; inw=1; fi ;;
      ' ' | $'\t')
        if [ "$inw" = 1 ]; then TOK+=("$w"); w=""; inw=0; fi ;;
      ';' | '&' | '|' | $'\n' | '(' | ')' | '`')
        if [ "$inw" = 1 ]; then TOK+=("$w"); w=""; inw=0; fi
        TOK+=("$SEP") ;;
      *) w+="$c"; inw=1 ;;
    esac
  done
  if [ "$inw" = 1 ]; then TOK+=("$w"); fi
  TOK+=("$SEP")
}
resolve_dir() { # resolve_dir <起点> <パス> → 絶対パス（解けないときは失敗）
  case "$2" in '' | - | '~'* | *'$'* | *'`'*) return 1 ;; esac
  [ -n "$1" ] || return 1
  (unset CDPATH; cd -- "$1" 2>/dev/null && cd -- "$2" 2>/dev/null && pwd -P)
}
branch_of() { # branch_of <パス> → ブランチ名（リベース中は元のブランチ）
  local b f
  b="$(git -C "$1" symbolic-ref --short -q HEAD 2>/dev/null || true)"
  if [ -z "$b" ]; then
    for f in rebase-merge/head-name rebase-apply/head-name; do
      f="$(git -C "$1" rev-parse --path-format=absolute --git-path "$f" 2>/dev/null || true)"
      if [ -n "$f" ] && [ -f "$f" ]; then b="$(sed 's#^refs/heads/##' "$f")"; break; fi
    done
  fi
  printf '%s' "$b"
}
check_target() { # check_target <パス（空なら解けない）> <サブコマンド> <コマンド中の指定>
  local dir="$1" sub="$2" desc="$3" b
  if [ -z "$dir" ]; then
    deny "git の操作先（$desc）を確かめられないため止めた（存在しない、または ~ や \$ を展開できない）。絶対パスで指定すること。$PROTECT_MSG"
  fi
  if ! git -C "$dir" rev-parse --git-dir >/dev/null 2>&1; then
    deny "git の操作先（$desc）が git のリポジトリでないため、ブランチを確かめられず止めた"
  fi
  b="$(branch_of "$dir")"
  [ -n "$b" ] || deny "git の操作先（$desc）のブランチを読めないため止めた"
  if [ "$b" = main ] || [ "$b" = develop ]; then
    # remote が 1 つもないリポジトリでは、push のほかは許可（上の cwd の判定と同じ）
    if [ "$sub" != push ] && no_remote "$dir"; then return 0; fi
    case "$sub" in
      push) deny "操作先（$desc）が $b ブランチのため push は禁止。$PROTECT_MSG" ;;
      commit)
        # コミットが 1 つもないリポジトリの最初のコミットだけは許可（develop を作るため）
        if git -C "$dir" rev-parse --verify -q HEAD >/dev/null 2>&1; then
          deny "操作先（$desc）が $b ブランチのため commit は禁止。$PROTECT_MSG"
        fi ;;
      *) deny "操作先（$desc）が $b ブランチのため、merge / cherry-pick / revert / am / rebase は禁止。$PROTECT_MSG" ;;
    esac
  fi
}

if has 'git[[:space:]]+(commit|rebase|merge|cherry-pick|revert|am|push)([[:space:]]|$)' \
   && printf '%s' "$flat" | grep -Eq -- '(^|[;&|(`[:space:]])(cd|pushd)([[:space:]]|$)|[[:space:]](-C|--git-dir)'; then
  tokenize "$raw_cmd"
  cur="$cwd"; cur_desc=""   # cd で移った先（解けないときは cur を空にする）
  seg=()
  for t in "${TOK[@]}"; do
    if [ "$t" != "$SEP" ]; then seg+=("$t"); continue; fi
    [ "${#seg[@]}" -gt 0 ] || continue
    k=0
    while [ "$k" -lt "${#seg[@]}" ] && [[ "${seg[k]}" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; do k=$((k + 1)); done
    if [ "$k" -lt "${#seg[@]}" ] && { [ "${seg[k]}" = cd ] || [ "${seg[k]}" = pushd ]; }; then
      p=""
      for ((m = k + 1; m < ${#seg[@]}; m++)); do
        case "${seg[m]}" in --) ;; -?*) ;; *) p="${seg[m]}"; break ;; esac
      done
      cur_desc="cd ${p:-（引数なし）}"
      if [ -n "$cur" ]; then cur="$(resolve_dir "$cur" "$p" || true)"; fi
      seg=(); continue
    fi
    for ((j = 0; j < ${#seg[@]}; j++)); do
      [ "${seg[j]##*/}" = git ] || continue
      dir="$cur"; desc="$cur_desc"; sub=""
      for ((m = j + 1; m < ${#seg[@]}; m++)); do
        w="${seg[m]}"; v=""
        case "$w" in
          -C | --git-dir) m=$((m + 1)); v="${seg[m]:-}" ;;
          -C?*) v="${w#-C}" ;;
          --git-dir=*) v="${w#--git-dir=}" ;;
          -c | --work-tree | --namespace | --config-env) m=$((m + 1)); continue ;;
          -*) continue ;;
          *) sub="$w"; break ;;
        esac
        desc="${desc:+$desc → }git ${w%%=*} $v"
        if [ -n "$dir" ]; then dir="$(resolve_dir "$dir" "$v" || true)"; fi
      done
      if [ -n "$desc" ]; then
        case "$sub" in commit | rebase | merge | cherry-pick | revert | am | push) check_target "$dir" "$sub" "$desc" ;; esac
      fi
      break
    done
    seg=()
  done
fi

# ---- GitHub 側の保護の確認: push / PR 作成の前に、main / develop の保護が有効かを確かめる ----
PROTECT_HOWTO='ユーザーに次を頼むこと：GitHub の Settings → Rules → Rulesets で、main と develop に「Restrict deletions」「Require a pull request before merging」「Block force pushes」をかけ、Enforcement を Active、Bypass list を空にする（.github/rulesets/protect-main-develop.json を「Import a ruleset」で読み込める）'
checker="$(dirname "${BASH_SOURCE[0]}")/check-remote-protection.sh"

protect_check() { # protect_check <push|pr> [リモート名 | URL | owner/repo]
  local out rc
  [ -f "$checker" ] || deny "GitHub 側の保護を確認できないため止めた（$checker がない）。ユーザーに状況を伝え、どうするか聞くこと"
  out="$(bash "$checker" "$cwd" "$1" "${2:-}")"
  rc=$?
  case $rc in
    0) ;;
    1) deny "GitHub 側の保護が足りないため止めた：$out。$PROTECT_HOWTO" ;;
    3) ask "$out。GitHub 側では止まらないので、push 先・PR の向き先が main / develop でないことを確かめてから許可すること" ;;
    *) deny "GitHub 側の保護を確認できないため止めた：${out:-原因不明}。ユーザーに状況を伝え、どうするか聞くこと" ;;
  esac
}

if has 'git[[:space:]]+push([[:space:]]|$)'; then
  # git push [オプション] [リモート] … の、最初のオプションでない語をリモートとみなす
  push_target=""
  read -ra words <<<"$(printf '%s' "$cmd" | grep -Eo 'git[[:space:]]+push([[:space:]][^;&|]*)?' | head -1)"
  for w in "${words[@]:2}"; do
    case "$w" in -*) ;; *) push_target="$w"; break ;; esac
  done
  set +e
  protect_check push "$push_target"
  set -e
fi

if has '(^|[;&|(`[:space:]])gh[[:space:]]+pr[[:space:]]+create([^[:alnum:]_-]|$)'; then
  pr_target="$(printf '%s' "$cmd" | grep -Eo -- '(-R|--repo)([[:space:]]+|=)[^[:space:];&|]+' | head -1 | sed -E 's/^(-R|--repo)([[:space:]]+|=)//' || true)"
  set +e
  protect_check pr "$pr_target"
  set -e
fi

exit 0
