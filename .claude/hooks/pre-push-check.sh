#!/bin/bash
# pre-push-check.sh
# PreToolUse — fires before any Bash tool call.
# Blocks git push against build-battle/merchant-console unless its tests
# and build both pass. Modeled on the real stdin/jq/permissionDecision
# convention already proven in ~/.claude/hooks/pre-bash-config-guard.sh —
# blocking is done through hookSpecificOutput, never through the script's
# own exit code.

INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty')

echo "$COMMAND" | grep -qE "git push" || exit 0

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../build-battle/merchant-console" && pwd)"

if [ ! -d "$APP_DIR" ]; then
  exit 0
fi

cd "$APP_DIR" || exit 0

TEST_OUTPUT=$(npm test 2>&1)
TEST_STATUS=$?

if [ $TEST_STATUS -ne 0 ]; then
  REASON=$(printf "Tests fail in build-battle/merchant-console — push blocked.\n\n%s" "$(echo "$TEST_OUTPUT" | tail -20)")
  jq -n --arg reason "$REASON" '{
    "hookSpecificOutput": {
      "hookEventName": "PreToolUse",
      "permissionDecision": "deny",
      "permissionDecisionReason": $reason
    }
  }'
  exit 0
fi

BUILD_OUTPUT=$(npm run build 2>&1)
BUILD_STATUS=$?

if [ $BUILD_STATUS -ne 0 ]; then
  REASON=$(printf "Build fails in build-battle/merchant-console — push blocked.\n\n%s" "$(echo "$BUILD_OUTPUT" | tail -20)")
  jq -n --arg reason "$REASON" '{
    "hookSpecificOutput": {
      "hookEventName": "PreToolUse",
      "permissionDecision": "deny",
      "permissionDecisionReason": $reason
    }
  }'
  exit 0
fi

exit 0
