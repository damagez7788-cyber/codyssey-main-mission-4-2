#!/usr/bin/env bash
set -euo pipefail
[[ $(cat /etc/codyssey-lab-id 2>/dev/null) == codyssey-isolated-lab-20261211 ]] || { echo '전용 실습 컨테이너에서만 실행하세요.';exit 1; }
[[ $(whoami) == learner ]] || { echo 'learner 계정으로 실행하세요.';exit 1; }
[[ -n ${LAB_TEST_VALUE:-} ]] || { echo '실습용 시험 값은 LAB_TEST_VALUE로 전달하세요. 값을 로그에 적지 않습니다.';exit 1; }
export AGENT_HOME=/srv/agent-app
export AGENT_PORT=15034
export AGENT_UPLOAD_DIR=$AGENT_HOME/upload_files
export AGENT_KEY_PATH=$AGENT_HOME/api_keys
exec 2>&1
PS4='+ $ ';set -x
whoami;id
sudo install -d -m 700 /opt/codyssey/backups
if ! sudo test -e /opt/codyssey/backups/sshd_config.pre4-2;then sudo cp /etc/ssh/sshd_config /opt/codyssey/backups/sshd_config.pre4-2;fi
# SSH를 건드리기 전에 허용 규칙부터 준비한다. 호스트 방화벽은 건드리지 않는다.
sudo ufw allow 20022/tcp
sudo ufw allow 15034/tcp
sudo ufw default deny incoming
sudo ufw default allow outgoing
for group in agent-common agent-core;do getent group "$group" >/dev/null || sudo groupadd "$group";done
for user in agent-admin agent-dev agent-test;do id "$user" >/dev/null 2>&1 || sudo useradd -m -s /bin/bash "$user";sudo usermod -aG agent-common "$user";done
sudo usermod -aG agent-core agent-admin
sudo usermod -aG agent-core agent-dev
for user in agent-admin agent-dev agent-test;do id "$user";done
printf 'agent-admin ALL=(root) NOPASSWD: /usr/sbin/ufw status\n' | sudo tee /etc/sudoers.d/agent-admin-status >/dev/null
sudo chmod 440 /etc/sudoers.d/agent-admin-status
sudo visudo -cf /etc/sudoers.d/agent-admin-status
sudo install -d -o agent-admin -g agent-common -m 2750 "$AGENT_HOME"
sudo install -d -o agent-dev -g agent-core -m 2750 "$AGENT_HOME/bin"
sudo install -d -o agent-dev -g agent-common -m 2770 "$AGENT_UPLOAD_DIR"
sudo install -d -o agent-dev -g agent-core -m 2770 "$AGENT_KEY_PATH"
sudo install -d -o agent-admin -g agent-core -m 2770 /var/log/agent-app
sudo setfacl -m u:agent-test:r-x,d:u:agent-test:r-x,d:u::rwx,d:g::rwx,d:m::rwx,d:o::--- "$AGENT_UPLOAD_DIR"
set +x
printf '%s\n' "$LAB_TEST_VALUE" | sudo tee "$AGENT_KEY_PATH/secret.key" >/dev/null
unset LAB_TEST_VALUE
set -x
sudo chown agent-admin:agent-core "$AGENT_KEY_PATH/secret.key"
sudo chmod 660 "$AGENT_KEY_PATH/secret.key"
printf 'export AGENT_HOME=/srv/agent-app\nexport AGENT_PORT=15034\nexport AGENT_UPLOAD_DIR=/srv/agent-app/upload_files\nexport AGENT_KEY_PATH=/srv/agent-app/api_keys\n' | sudo tee /etc/profile.d/agent-env.sh >/dev/null
sudo chmod 644 /etc/profile.d/agent-env.sh
sudo -iu agent-admin env | grep '^AGENT_'
sudo -u agent-admin bash -c 'printf "admin sample\n" > /srv/agent-app/upload_files/admin.txt'
sudo -u agent-dev bash -c 'printf "dev sample\n" > /srv/agent-app/upload_files/dev.txt'
sudo -u agent-test cat "$AGENT_UPLOAD_DIR/dev.txt"
denied(){ local label=$1;shift;set +e;"$@";local result=$?;set -e;printf '[expected denied] %s exit=%s\n' "$label" "$result";[[ $result -ne 0 ]]; }
denied 'test cannot create' sudo -u agent-test touch "$AGENT_UPLOAD_DIR/blocked.txt"
denied 'test cannot alter inherited file' sudo -u agent-test sh -c 'echo forbidden >> /srv/agent-app/upload_files/dev.txt'
denied 'test cannot read key directory' sudo -u agent-test ls "$AGENT_KEY_PATH"
denied 'test cannot read log directory' sudo -u agent-test ls /var/log/agent-app
sudo getfacl "$AGENT_UPLOAD_DIR" "$AGENT_UPLOAD_DIR/dev.txt"
sudo stat -c '%a %U:%G %n' "$AGENT_KEY_PATH" "$AGENT_KEY_PATH/secret.key" /var/log/agent-app
# 격리 컨테이너에서만 기존 SSH 연결을 보존하며 수신 데몬을 전환한다.
sudo mkdir -p /run/sshd
mkdir -p "$HOME/.ssh";chmod 700 "$HOME/.ssh"
if [[ ! -f $HOME/.ssh/codyssey_lab ]];then ssh-keygen -q -t ed25519 -N '' -f "$HOME/.ssh/codyssey_lab";fi
cp "$HOME/.ssh/codyssey_lab.pub" "$HOME/.ssh/authorized_keys";chmod 600 "$HOME/.ssh/authorized_keys"
sudo cat /etc/ssh/ssh_host_ed25519_key.pub | awk '{print "127.0.0.1,[127.0.0.1]:20022 "$1" "$2}' > "$HOME/.ssh/known_hosts"
sudo /usr/sbin/sshd -p 22 -o PidFile=/run/sshd-before.pid
rm -f /tmp/codyssey-ssh-switched /tmp/codyssey-ssh-connected
ssh -i "$HOME/.ssh/codyssey_lab" -o BatchMode=yes -o StrictHostKeyChecking=yes -p 22 learner@127.0.0.1 'touch /tmp/codyssey-ssh-connected; while [ ! -e /tmp/codyssey-ssh-switched ];do sleep 0.2;done;echo OLD_SESSION_SURVIVED' >/tmp/codyssey-old-ssh.txt 2>&1 & old_connection=$!
for attempt in {1..50};do [[ -e /tmp/codyssey-ssh-connected ]] && break;sleep 0.1;done
[[ -e /tmp/codyssey-ssh-connected ]] || { echo 'Initial SSH connection failed';exit 1; }
printf 'Port 20022\nPermitRootLogin no\nPasswordAuthentication no\n' | sudo tee /etc/ssh/sshd_config.d/00-codyssey.conf >/dev/null
sudo /usr/sbin/sshd -t
sudo kill -TERM "$(sudo cat /run/sshd-before.pid)"
sudo /usr/sbin/sshd
touch /tmp/codyssey-ssh-switched
wait "$old_connection"
cat /tmp/codyssey-old-ssh.txt
ssh -i "$HOME/.ssh/codyssey_lab" -o BatchMode=yes -o StrictHostKeyChecking=yes -p 20022 learner@127.0.0.1 whoami
sudo /usr/sbin/sshd -T | grep -E '^(port|permitrootlogin|passwordauthentication) '
ss -tlnH | grep ':20022'
sudo ufw --force enable
sudo ufw status verbose
sudo -u agent-admin sudo -n /usr/sbin/ufw status
denied 'admin cannot run arbitrary sudo' sudo -u agent-admin sudo -n /usr/bin/id
printf 'ACCESS_CONFIGURATION_CHECKS_PASSED\n'
