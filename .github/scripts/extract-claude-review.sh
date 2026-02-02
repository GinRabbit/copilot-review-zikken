#!/usr/bin/env bash
set -euo pipefail

# Claude Code Actionの実行結果からレビュー内容を抽出するスクリプト

EXECUTION_FILE="${1:-}"
OUTPUT_FILE="${2:-}"

if [ -z "$EXECUTION_FILE" ] || [ -z "$OUTPUT_FILE" ]; then
  echo "Usage: $0 <execution_file> <output_file>" >&2
  exit 1
fi

if [ ! -f "$EXECUTION_FILE" ]; then
  echo "Error: Execution file not found: $EXECUTION_FILE" >&2
  exit 1
fi

echo "Extracting review from: $EXECUTION_FILE"
echo "Output to: $OUTPUT_FILE"

# JSONファイルから最後のassistantターンのコンテンツを抽出
# 構造: Turn[] -> Turn.message.content[] -> ContentItem.text
jq -r '
  map(select(.type == "assistant"))
  | .[-1].message.content
  | if type == "array" then
      map(select(.type == "text") | .text) | join("\n\n")
    else
      .
    end
' "$EXECUTION_FILE" > "$OUTPUT_FILE" 2>&1 || {
  echo "⚠️ Primary jq query failed, trying fallback..." >&2

  # フォールバック: 最後のtext typeのcontentを探す
  jq -r '.. | objects | select(.type == "text") | .text' "$EXECUTION_FILE" \
    | tail -n 100 > "$OUTPUT_FILE" 2>&1 || {
    echo "Error: Failed to extract content" >&2
    exit 1
  }
}

# 結果が空でないことを確認
if [ ! -s "$OUTPUT_FILE" ] || grep -q "^null$" "$OUTPUT_FILE"; then
  echo "Error: Extracted content is empty or null" >&2
  exit 1
fi

echo "✓ Successfully extracted $(wc -l < "$OUTPUT_FILE") lines"
