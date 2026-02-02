#!/usr/bin/env bash
set -euo pipefail

# extract-claude-review.shのテストスクリプト

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EXTRACT_SCRIPT="$SCRIPT_DIR/extract-claude-review.sh"

echo "=== Testing extract-claude-review.sh ==="

# テスト1: サンプルJSONでの正常系テスト
echo ""
echo "Test 1: Normal case with sample JSON"
SAMPLE_JSON=$(mktemp)
cat > "$SAMPLE_JSON" <<'EOF'
[
  {
    "type": "system",
    "subtype": "init"
  },
  {
    "type": "user",
    "message": {
      "content": [
        {
          "type": "text",
          "text": "User message"
        }
      ]
    }
  },
  {
    "type": "assistant",
    "message": {
      "content": [
        {
          "type": "text",
          "text": "## 🔴 重大な問題 (High)\n\n問題1の詳細\n\n## 🟡 中程度の問題 (Medium)\n\n問題2の詳細"
        }
      ]
    }
  }
]
EOF

OUTPUT_FILE=$(mktemp)
if bash "$EXTRACT_SCRIPT" "$SAMPLE_JSON" "$OUTPUT_FILE"; then
  echo "✓ Test 1 passed"
  echo "Output preview:"
  head -n 5 "$OUTPUT_FILE"
else
  echo "✗ Test 1 failed"
  exit 1
fi

# テスト2: 複数のassistantメッセージがある場合
echo ""
echo "Test 2: Multiple assistant messages"
SAMPLE_JSON2=$(mktemp)
cat > "$SAMPLE_JSON2" <<'EOF'
[
  {
    "type": "assistant",
    "message": {
      "content": [
        {
          "type": "text",
          "text": "First assistant message"
        }
      ]
    }
  },
  {
    "type": "user",
    "message": {
      "content": [
        {
          "type": "text",
          "text": "Another user message"
        }
      ]
    }
  },
  {
    "type": "assistant",
    "message": {
      "content": [
        {
          "type": "text",
          "text": "## Final Review\n\nThis should be extracted"
        }
      ]
    }
  }
]
EOF

OUTPUT_FILE2=$(mktemp)
if bash "$EXTRACT_SCRIPT" "$SAMPLE_JSON2" "$OUTPUT_FILE2"; then
  CONTENT=$(cat "$OUTPUT_FILE2")
  if [[ "$CONTENT" == *"Final Review"* ]]; then
    echo "✓ Test 2 passed - Extracted last assistant message"
  else
    echo "✗ Test 2 failed - Did not extract last assistant message"
    echo "Got: $CONTENT"
    exit 1
  fi
else
  echo "✗ Test 2 failed"
  exit 1
fi

# テスト3: 不正なJSONでエラーハンドリング
echo ""
echo "Test 3: Invalid JSON error handling"
INVALID_JSON=$(mktemp)
echo "invalid json" > "$INVALID_JSON"

OUTPUT_FILE3=$(mktemp)
if bash "$EXTRACT_SCRIPT" "$INVALID_JSON" "$OUTPUT_FILE3" 2>/dev/null; then
  echo "✗ Test 3 failed - Should have failed on invalid JSON"
  exit 1
else
  echo "✓ Test 3 passed - Correctly failed on invalid JSON"
fi

# クリーンアップ
rm -f "$SAMPLE_JSON" "$SAMPLE_JSON2" "$INVALID_JSON" "$OUTPUT_FILE" "$OUTPUT_FILE2" "$OUTPUT_FILE3"

echo ""
echo "=== All tests passed! ==="
