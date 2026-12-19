#!/bin/bash
# Task delegation script for Claude instances
# Usage: ./delegate-task.sh "task-name" "task description"

set -euo pipefail

if [ $# -lt 2 ]; then
    echo "Usage: $0 \"task-name\" \"task description\""
    exit 1
fi

TASK_NAME="$1"
TASK_DESCRIPTION="$2"
TASK_DIR="$(pwd)/${TASK_NAME}"
REPO_DIR="${TASK_DIR}/strive"
PROGRESS_FILE="${TASK_DIR}/progress.md"

if [ -e "${REPO_DIR}" ]; then
    echo "Task '${TASK_NAME}' already exists at ${REPO_DIR}; pick another name."
    exit 1
fi

mkdir -p "${TASK_DIR}"
git clone https://github.com/mikaelweiss/Strive.git "${REPO_DIR}"
git -C "${REPO_DIR}" switch -c "${TASK_NAME}"

cat > "${PROGRESS_FILE}" <<EOF
# Task: ${TASK_NAME}

**Description:** ${TASK_DESCRIPTION}

**Status:** Started

**Progress Log:**
- $(date): Task started
EOF

echo "Starting Claude instance for task: ${TASK_NAME}"
echo "Working directory: ${REPO_DIR}"

cd "${REPO_DIR}"
claude -p "You are a master iOS app developer working on the Strive project, on branch ${TASK_NAME}.

Your current task: ${TASK_DESCRIPTION}

Follow these steps:
1. Update ${PROGRESS_FILE} throughout your work to track progress
2. Implement the requested feature/fix
3. Test your implementation if possible
4. Mark the task as complete in ${PROGRESS_FILE} when finished
5. Push the branch and open a pull request with the change" \
    --add-dir "${TASK_DIR}" \
    --allowedTools "Bash" "Read" "Write" "Edit" "Glob" "Grep" "Agent" \
    --disallowedTools "Bash(sudo *)" "Bash(rm *)" \
    < /dev/null > "${TASK_DIR}/claude.log" 2>&1 &

CLAUDE_PID=$!
echo "${CLAUDE_PID}" > "${TASK_DIR}/.claude_pid"

echo "Claude instance started with PID: ${CLAUDE_PID}"
echo "Check progress in: ${PROGRESS_FILE} (output in ${TASK_DIR}/claude.log)"
