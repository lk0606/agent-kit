#!/usr/bin/env bash
#
# agent-kit installer
# Maps rules/ and skills/ in this repo to each coding agent's native files.
#
set -eo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RULES_DIR="$ROOT/rules"
SKILLS_DIR="$ROOT/skills"

ACTION=""
TOOL=""
SCOPE=""
TYPE="all"
ONLY=""
LINK=0
FORCE=0
DRY_RUN=0
TARGET_DIR="$PWD"

usage() {
  cat <<'EOF'
agent-kit installer

Usage:
  scripts/install.sh list
  scripts/install.sh install   --tool <tool> --scope <scope> [options]
  scripts/install.sh uninstall --tool <tool> --scope <scope> [options]

Options:
  --tool <tool>        codebuddy | trae | trae-cn | cursor | codex | all
  --scope <scope>      project | global
  --type <type>        rules | skills | all            (default: all)
  --only <names>       comma-separated rule/skill names (default: all)
  --target-dir <dir>   project root for --scope project (default: current dir)
  --link               symlink instead of copying (rule files and skill dirs)
  --force              overwrite existing files/dirs
  --dry-run            print planned actions without writing anything
  -h, --help           show this help

Install paths:
  rules (project)
    codebuddy          .codebuddy/rules/<name>/RULE.mdc
    trae, trae-cn      .trae/rules/<name>.md
    cursor             .cursor/rules/<name>.mdc
    codex              AGENTS.md (managed block, markers <!-- agent-kit:start <name> -->)

  rules (global)
    trae               ~/.trae/user_rules/<name>.md
    trae-cn            ~/.trae-cn/user_rules/<name>.md
    codex              ~/.codex/AGENTS.md (managed block)
    codebuddy, cursor  not file-installable (skipped with a notice)

  skills (project)
    codebuddy          .codebuddy/skills/<name>/
    trae, trae-cn      .trae/skills/<name>/
    cursor             .cursor/skills/<name>/
    codex              .agents/skills/<name>/

  skills (global)
    codebuddy          ~/.codebuddy/skills/<name>/
    trae               ~/.trae/skills/<name>/
    trae-cn            ~/.trae-cn/skills/<name>/
    cursor             ~/.cursor/skills/<name>/
    codex              ~/.agents/skills/<name>/

  --tool all uses shared paths to avoid duplicate copies:
    project skills     .codebuddy/skills + .agents/skills
    global skills      ~/.codebuddy, ~/.trae, ~/.trae-cn, ~/.agents
    project rules      CodeBuddy + .trae/rules + .cursor/rules + AGENTS.md
    global rules       Trae + Trae CN + Codex (CodeBuddy/Cursor skipped)
EOF
}

die() { echo "error: $*" >&2; exit 1; }
note() { echo "note: $*"; }

pretty() {
  local p="$1"
  if [ -n "${HOME:-}" ]; then
    printf '%s' "${p/#$HOME/~}"
  else
    printf '%s' "$p"
  fi
}

# ---------------------------------------------------------------- item lists

validate_only() {
  [ -z "$ONLY" ] && return 0
  echo "$ONLY" | tr ',' '\n' | while IFS= read -r n; do
    [ -z "$n" ] && continue
    found=0
    case "$TYPE" in
      rules|all)
        for d in "$RULES_DIR"/*/; do
          [ -f "$d/RULE.mdc" ] || continue
          if [ "$(basename "$d")" = "$n" ]; then found=1; fi
        done
        ;;
    esac
    case "$TYPE" in
      skills|all)
        for d in "$SKILLS_DIR"/*/; do
          [ -f "$d/SKILL.md" ] || continue
          if [ "$(basename "$d")" = "$n" ]; then found=1; fi
        done
        ;;
    esac
    if [ "$found" != 1 ]; then
      echo "error: unknown item for --type $TYPE in --only: $n" >&2
      exit 1
    fi
  done
}

selected() {
  [ -z "$ONLY" ] && return 0
  case ",$ONLY," in
    *",$1,"*) return 0 ;;
  esac
  return 1
}

# ---------------------------------------------------------------- descriptions

describe() {
  awk '
    NR == 1 && $0 == "---" { fm = 1; next }
    fm == 1 && $0 == "---" { exit }
    fm == 1 && /^description:/ {
      sub(/^description:[[:space:]]*/, "")
      gsub(/^"|"$/, "")
      cut = (length($0) > 88) ? substr($0, 1, 88) "..." : $0
      print cut
      exit
    }
  ' "$1"
}

list_items() {
  echo "Rules ($(pretty "$RULES_DIR")):"
  found=0
  for d in "$RULES_DIR"/*/; do
    [ -f "$d/RULE.mdc" ] || continue
    found=1
    printf '  %-28s %s\n' "$(basename "$d")" "$(describe "$d/RULE.mdc")"
  done
  [ "$found" = 1 ] || echo "  (none)"
  echo
  echo "Skills ($(pretty "$SKILLS_DIR")):"
  found=0
  for d in "$SKILLS_DIR"/*/; do
    [ -f "$d/SKILL.md" ] || continue
    found=1
    printf '  %-28s %s\n' "$(basename "$d")" "$(describe "$d/SKILL.md")"
  done
  [ "$found" = 1 ] || echo "  (none)"
}

# ---------------------------------------------------------------- target paths

# Expand tool for a kind/scope; "all" becomes the minimal covering set.
tools_for() {
  kind="$1"; tool="$2"; scope="$3"
  if [ "$tool" != "all" ]; then
    echo "$tool"
    return 0
  fi
  if [ "$kind" = "rules" ]; then
    if [ "$scope" = "project" ]; then
      printf '%s\n' codebuddy trae cursor codex
    else
      printf '%s\n' trae trae-cn codex
    fi
  else
    if [ "$scope" = "project" ]; then
      printf '%s\n' codebuddy agents
    else
      printf '%s\n' codebuddy trae trae-cn agents
    fi
  fi
}

rule_dest() {
  tool="$1"; scope="$2"; name="$3"
  case "$scope:$tool" in
    project:codebuddy) printf '%s\n' "$TARGET_DIR/.codebuddy/rules/$name/RULE.mdc" ;;
    project:trae|project:trae-cn) printf '%s\n' "$TARGET_DIR/.trae/rules/$name.md" ;;
    project:cursor) printf '%s\n' "$TARGET_DIR/.cursor/rules/$name.mdc" ;;
    global:trae) printf '%s\n' "$HOME/.trae/user_rules/$name.md" ;;
    global:trae-cn) printf '%s\n' "$HOME/.trae-cn/user_rules/$name.md" ;;
    *) return 1 ;;
  esac
}

skill_dest() {
  tool="$1"; scope="$2"; name="$3"
  case "$scope:$tool" in
    project:codebuddy) printf '%s\n' "$TARGET_DIR/.codebuddy/skills/$name" ;;
    project:trae|project:trae-cn) printf '%s\n' "$TARGET_DIR/.trae/skills/$name" ;;
    project:cursor) printf '%s\n' "$TARGET_DIR/.cursor/skills/$name" ;;
    project:codex|project:agents) printf '%s\n' "$TARGET_DIR/.agents/skills/$name" ;;
    global:codebuddy) printf '%s\n' "$HOME/.codebuddy/skills/$name" ;;
    global:trae) printf '%s\n' "$HOME/.trae/skills/$name" ;;
    global:trae-cn) printf '%s\n' "$HOME/.trae-cn/skills/$name" ;;
    global:cursor) printf '%s\n' "$HOME/.cursor/skills/$name" ;;
    global:codex|global:agents) printf '%s\n' "$HOME/.agents/skills/$name" ;;
    *) return 1 ;;
  esac
}

# ---------------------------------------------------------------- copy / link

install_path() {
  src="$1"; dest="$2"; is_dir="$3"; label="$4"
  if [ "$DRY_RUN" = 1 ]; then
    if [ "$LINK" = 1 ]; then
      echo "[dry-run] link $label -> $(pretty "$dest")"
    else
      echo "[dry-run] copy $label -> $(pretty "$dest")"
    fi
    return 0
  fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    if [ "$FORCE" != 1 ]; then
      echo "skip (exists): $(pretty "$dest")  [use --force to overwrite]"
      return 0
    fi
    rm -rf "$dest"
  fi
  mkdir -p "$(dirname "$dest")"
  if [ "$LINK" = 1 ]; then
    ln -s "$src" "$dest"
    echo "linked $label -> $(pretty "$dest")"
  elif [ "$is_dir" = 1 ]; then
    cp -R "$src" "$dest"
    echo "installed $label -> $(pretty "$dest")"
  else
    cp "$src" "$dest"
    echo "installed $label -> $(pretty "$dest")"
  fi
}

remove_path() {
  dest="$1"; label="$2"
  if [ "$DRY_RUN" = 1 ]; then
    echo "[dry-run] remove $label -> $(pretty "$dest")"
    return 0
  fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    rm -rf "$dest"
    echo "removed $label -> $(pretty "$dest")"
  else
    echo "skip (not found): $(pretty "$dest")"
  fi
}

# ---------------------------------------------------------------- Codex AGENTS.md

codex_agents_file() {
  if [ "$SCOPE" = "project" ]; then
    printf '%s\n' "$TARGET_DIR/AGENTS.md"
  else
    printf '%s\n' "$HOME/.codex/AGENTS.md"
  fi
}

strip_frontmatter() {
  awk '
    NR == 1 && $0 == "---" { fm = 1; next }
    fm == 1 && $0 == "---" { fm = 0; next }
    fm != 1 { print }
  ' "$1"
}

codex_install_block() {
  name="$1"; src="$2"
  dest="$(codex_agents_file)"
  begin="<!-- agent-kit:start $name -->"
  end="<!-- agent-kit:end $name -->"

  blockfile="$(mktemp)"
  {
    printf '%s\n' "$begin"
    printf '%s\n' "<!-- managed by agent-kit, do not edit manually -->"
    strip_frontmatter "$src"
    printf '%s\n' "$end"
  } > "$blockfile"

  if [ "$DRY_RUN" = 1 ]; then
    echo "[dry-run] inject codex rule $name -> $(pretty "$dest")"
    rm -f "$blockfile"
    return 0
  fi

  mkdir -p "$(dirname "$dest")"
  if [ -f "$dest" ] && grep -qF "$begin" "$dest"; then
    tmp="$(mktemp)"
    awk -v b="$begin" -v e="$end" -v bf="$blockfile" '
      $0 == b { inblock = 1; while ((getline line < bf) > 0) print line; close(bf); next }
      inblock && $0 == e { inblock = 0; next }
      !inblock { print }
    ' "$dest" > "$tmp"
    mv "$tmp" "$dest"
    echo "updated codex rule $name -> $(pretty "$dest")"
  else
    if [ -f "$dest" ] && [ -s "$dest" ]; then
      printf '\n' >> "$dest"
    fi
    cat "$blockfile" >> "$dest"
    echo "installed codex rule $name -> $(pretty "$dest")"
  fi
  rm -f "$blockfile"
}

codex_remove_block() {
  name="$1"
  dest="$(codex_agents_file)"
  begin="<!-- agent-kit:start $name -->"
  end="<!-- agent-kit:end $name -->"

  if [ ! -f "$dest" ] || ! grep -qF "$begin" "$dest"; then
    echo "skip (not found): codex rule $name in $(pretty "$dest")"
    return 0
  fi
  if [ "$DRY_RUN" = 1 ]; then
    echo "[dry-run] remove codex rule $name from $(pretty "$dest")"
    return 0
  fi
  tmp="$(mktemp)"
  awk -v b="$begin" -v e="$end" '
    $0 == b { inblock = 1; next }
    inblock && $0 == e { inblock = 0; next }
    inblock { next }
    { print }
  ' "$dest" > "$tmp"
  mv "$tmp" "$dest"
  if ! grep -q '[^[:space:]]' "$dest"; then
    rm -f "$dest"
  fi
  echo "removed codex rule $name -> $(pretty "$dest")"
}

# ---------------------------------------------------------------- install / uninstall

do_install() {
  if [ "$TYPE" = "rules" ] || [ "$TYPE" = "all" ]; then
    for d in "$RULES_DIR"/*/; do
      [ -f "$d/RULE.mdc" ] || continue
      name="$(basename "$d")"
      selected "$name" || continue
      src="$d/RULE.mdc"
      for t in $(tools_for rules "$TOOL" "$SCOPE"); do
        if [ "$t" = "codex" ]; then
          codex_install_block "$name" "$src"
          continue
        fi
        if [ "$SCOPE" = "global" ] && { [ "$t" = "codebuddy" ] || [ "$t" = "cursor" ]; }; then
          note "rules --scope global is not file-installable for $t; skipped $name"
          continue
        fi
        dest="$(rule_dest "$t" "$SCOPE" "$name")" || continue
        install_path "$src" "$dest" 0 "rule $name ($t)"
      done
    done
  fi

  if [ "$TYPE" = "skills" ] || [ "$TYPE" = "all" ]; then
    for d in "$SKILLS_DIR"/*/; do
      [ -f "$d/SKILL.md" ] || continue
      name="$(basename "$d")"
      selected "$name" || continue
      src="${d%/}"
      for t in $(tools_for skills "$TOOL" "$SCOPE"); do
        dest="$(skill_dest "$t" "$SCOPE" "$name")" || continue
        install_path "$src" "$dest" 1 "skill $name ($t)"
      done
    done
  fi
}

do_uninstall() {
  if [ "$TYPE" = "rules" ] || [ "$TYPE" = "all" ]; then
    for d in "$RULES_DIR"/*/; do
      [ -f "$d/RULE.mdc" ] || continue
      name="$(basename "$d")"
      selected "$name" || continue
      for t in $(tools_for rules "$TOOL" "$SCOPE"); do
        if [ "$t" = "codex" ]; then
          codex_remove_block "$name"
          continue
        fi
        if [ "$SCOPE" = "global" ] && { [ "$t" = "codebuddy" ] || [ "$t" = "cursor" ]; }; then
          note "rules --scope global is not file-installable for $t; skipped $name"
          continue
        fi
        dest="$(rule_dest "$t" "$SCOPE" "$name")" || continue
        remove_path "$dest" "rule $name ($t)"
      done
    done
  fi

  if [ "$TYPE" = "skills" ] || [ "$TYPE" = "all" ]; then
    for d in "$SKILLS_DIR"/*/; do
      [ -f "$d/SKILL.md" ] || continue
      name="$(basename "$d")"
      selected "$name" || continue
      for t in $(tools_for skills "$TOOL" "$SCOPE"); do
        dest="$(skill_dest "$t" "$SCOPE" "$name")" || continue
        remove_path "$dest" "skill $name ($t)"
      done
    done
  fi
}

# ---------------------------------------------------------------- args

[ $# -gt 0 ] || { usage; exit 1; }

case "$1" in
  list|install|uninstall) ACTION="$1"; shift ;;
  -h|--help|help) usage; exit 0 ;;
  *) usage >&2; die "unknown command: $1" ;;
esac

while [ $# -gt 0 ]; do
  case "$1" in
    --tool) [ $# -ge 2 ] || die "--tool needs a value"; TOOL="$2"; shift 2 ;;
    --scope) [ $# -ge 2 ] || die "--scope needs a value"; SCOPE="$2"; shift 2 ;;
    --type) [ $# -ge 2 ] || die "--type needs a value"; TYPE="$2"; shift 2 ;;
    --only) [ $# -ge 2 ] || die "--only needs a value"; ONLY="$2"; shift 2 ;;
    --target-dir) [ $# -ge 2 ] || die "--target-dir needs a value"; TARGET_DIR="$2"; shift 2 ;;
    --link) LINK=1; shift ;;
    --force) FORCE=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
done

if [ "$ACTION" = "list" ]; then
  list_items
  exit 0
fi

[ -n "$TOOL" ] || die "--tool is required"
[ -n "$SCOPE" ] || die "--scope is required"
case "$TOOL" in
  codebuddy|trae|trae-cn|cursor|codex|all) ;;
  *) die "unknown --tool: $TOOL" ;;
esac
case "$SCOPE" in
  project|global) ;;
  *) die "unknown --scope: $SCOPE" ;;
esac
case "$TYPE" in
  rules|skills|all) ;;
  *) die "unknown --type: $TYPE" ;;
esac

TARGET_DIR="${TARGET_DIR%/}"
[ -n "$TARGET_DIR" ] || TARGET_DIR="/"

validate_only

case "$ACTION" in
  install) do_install ;;
  uninstall) do_uninstall ;;
esac
