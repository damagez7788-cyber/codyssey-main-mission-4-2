#!/usr/bin/env bash
set -euo pipefail
[[ $(cat /etc/codyssey-lab-id 2>/dev/null) == codyssey-isolated-lab-20261211 ]] || exit 1
[[ $(whoami) == learner ]] || exit 1
source /etc/profile.d/agent-env.sh
case $(uname -m) in x86_64) name=agent-app-linux-x86;;aarch64)name=agent-app-linux-arm64;;*)echo '지원하지 않는 아키텍처';exit 1;;esac
source_file=/opt/codyssey/provided/$name
[[ -f $source_file ]] || { echo '공식 제공 실행 파일이 없습니다. 임의 프로그램으로 대체하지 않습니다.';exit 1; }
sudo install -o agent-admin -g agent-core -m 750 "$source_file" "$AGENT_HOME/$name"
sha256sum "$source_file"
sudo sha256sum "$AGENT_HOME/$name"
sudo -u agent-admin env AGENT_HOME="$AGENT_HOME" AGENT_PORT="$AGENT_PORT" AGENT_UPLOAD_DIR="$AGENT_UPLOAD_DIR" AGENT_KEY_PATH="$AGENT_KEY_PATH" "$AGENT_HOME/$name" >/tmp/codyssey-agent-boot.txt 2>&1 &
printf '부팅 출력은 /tmp/codyssey-agent-boot.txt에서 확인합니다. READY와 포트·프로세스 수를 별도로 확인해야 완료입니다.\n'
