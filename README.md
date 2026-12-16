# 역할별 접근과 서버 문단속

강준권 · 본과정 4-2.
4-1의 전용 컨테이너를 유지하며 learner 일반 계정으로 configure.sh를 실행합니다. 관리자 작업만 sudo를 사용합니다. 실행 전에 docs/rollback-before-change.md를 작성했습니다.

configure.sh는 컨테이너 표시·일반 계정을 검사하고 실습용 시험 값은 LAB_TEST_VALUE 환경변수로만 받아 기록에서 제외합니다. 그룹은 agent-common(세 계정), agent-core(admin/dev)이고 learner는 두 그룹에 넣지 않습니다. upload_files는 공용 rwx, agent-test만 ACL·기본 ACL로 읽기/통과만 허용합니다. api_keys·로그는 핵심 그룹만 접근하고 secret.key는 핵심 그룹까지 권한을 좁힙니다.

UFW는 컨테이너에서 적용·점검하기 쉽고 필요한 두 포트만 표현하기 쉬워 선택했습니다. SSH 변경 전에 포트 허용·백업·문법 검사를 하고 기존 연결을 유지한 채 새 20022 연결로 확인합니다. root 원격 로그인은 차단합니다. 실습용 SSH 키는 컨테이너 안에만 만들고 개인키를 결과물에 복사하지 않습니다. 방화벽·접속 정책은 호스트와 기존 업무 서버에 적용하지 않습니다.

AGENT_HOME=/srv/agent-app, AGENT_PORT=15034, UPLOAD_DIR과 KEY_PATH는 그 아래 upload_files/api_keys 디렉터리입니다. /etc/profile.d/agent-env.sh로 새 로그인 셸에 유지합니다. 절대 경로를 쓰면 실행 위치·사용자 홈에 따라 다른 파일을 읽는 문제를 줄일 수 있습니다. 키 값은 인증 자료이므로 내용 대신 파일 존재·권한·접근 거부만 기록합니다.

공식 자료: 코디세이 이 미션의 **서버문단속_제공자료.zip**. 일반 계정으로 제공 바이너리를 원본 그대로 실행해야 하므로 임의 앱으로 대체하지 않습니다. start_agent.sh는 아키텍처에 맞는 공식 파일이 있을 때만 설치합니다. 원본·설치 파일 SHA256을 비교하고 부팅 출력 5단계 OK, Agent READY, 0.0.0.0:15034, agent-admin 소유 앱 프로세스 2개를 별도로 확인합니다.

## 과제 목표와 확인 위치

아래는 과제에서 연습하는 내용을 구현과 실행 기록에 연결한 설명입니다. 각 항목 끝에서 평가자에게 보여줄 자료를 바로 열 수 있습니다.

### 1. 역할에 따라 폴더를 다르게 열어주기

사용자를 그룹으로 묶어 공통 접근을 부여하고, ACL로 특정 계정의 권한을 더 좁혔습니다. 업로드 폴더와 키·로그 폴더의 접근 범위를 다르게 검증했습니다.

**평가자에게 보여줄 곳**

계정별 권한 출력에서 테스트 역할의 허용·거부 결과를 보여줍니다. [역할과 ACL 기록](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/evidence/access-config.txt#L74-L86)

### 2. 서버 접속과 방화벽 규칙 확인하기

SSH 접속 설정은 누가 서버에 로그인할 수 있는지를, 방화벽은 어떤 통신을 받을지를 정합니다. 전용 컨테이너에서 포트와 실제 적용 설정을 확인했습니다.

**평가자에게 보여줄 곳**

설정 스크립트와 적용 후 접속·방화벽 기록을 보여줍니다. [설정 코드](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/configure.sh) · [SSH·방화벽 확인](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/evidence/access-config.txt#L194-L206)

### 3. 공식 앱이 실제로 준비됐는지 확인하기

설정 성공 여부와 앱이 요청을 받을 준비가 됐는지를 각각 확인했습니다. 공식 앱의 부팅 단계, READY 표시, 수신 포트와 프로세스가 증거입니다.

**평가자에게 보여줄 곳**

공식 앱 실행 기록을 열고 READY와 프로세스·포트를 가리킵니다. [공식 앱 실행 기록](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/evidence/official-app.txt#L60-L70)

```sh
docker cp configure.sh codyssey-main-linux-20261211:/opt/codyssey/configure.sh
docker exec -u learner -e LAB_TEST_VALUE codyssey-main-linux-20261211 bash /opt/codyssey/configure.sh
```

첫 줄은 이 설정 스크립트를 지정 컨테이너 안에 복사하고, 둘째는 호스트 환경변수의 실습용 값만 전달해 일반 계정으로 실행합니다. 값 자체를 명령·로그에 적지 마세요. `id`는 소속, `getfacl`은 계정별 추가 권한, `ss`는 실제 수신 포트, `sshd -T`는 적용 설정입니다. expected denied는 의도한 거부이며 ACCESS_CONFIGURATION_CHECKS_PASSED는 설정 검사의 종료 표시입니다. 이 표시는 Agent READY 확인까지 대신하지 않습니다.

실제 수행 내역·체크리스트는 docs/worklog.md와 evidence에 기록합니다. 공식 ZIP과 실제 앱 실행 검증을 완료했으며, 제출·설명 연습과 구분합니다. 코디세이 공식 평가 요청은 별도 단계입니다.

## 공식 프로그램 실행 확인

2026-12-11 공식 ZIP을 받아 부팅 점검 5/5, Agent READY, 일반 계정 프로세스 2개, 0.0.0.0:15034 리슨과 SSH/UFW 실행 상태를 검증했습니다. [실제 출력](evidence/official-app.txt) · [수행 내역](docs/worklog.md). 원본 바이너리는 provided/에 보존하며 Git에서 제외합니다. 공식 앱 코드를 수정하거나 대체하지 않았습니다. 여기까지는 격리 컨테이너 실습이며 외부 운영 환경의 보안 인증이 아닙니다.

## SSH 정책의 효과와 부팅 실패 진단

기본 포트에서 실습 포트로 옮기면 기본 포트만 검사하는 자동 접속 시도가 줄어 로그의 잡음이 감소합니다. 포트 번호는 인증 수단이 아니므로 접근 허용 범위와 키 인증은 그대로 필요합니다. root 직접 로그인을 끄면 관리자 계정으로 바로 접속하는 경로가 차단되고, 승인된 일반 계정의 인증과 별도의 승격 절차를 거쳐야 하므로 무작위 비밀번호 시도의 영향이 줄어듭니다. 포트 변경보다 키 기반 인증, 제한된 접속 범위 및 직접 root 로그인 차단이 핵심입니다.

| 부팅 단계 | 실패 시 먼저 볼 항목과 판정 근거 |
| --- | --- |
| 펌웨어 | 전원 상태와 펌웨어 화면에서 부팅 디스크가 보이는지 확인. 장치 목록이 비어 있으면 OS 설정 이전 문제 |
| 부트로더 | 부팅 항목과 GRUB 오류 메시지 확인. 펌웨어가 디스크를 찾았는데 커널을 선택할 수 없으면 로더 설정 우선 |
| 커널과 initramfs | 커널 화면에서 루트 장치·드라이버 관련 오류 확인. root 파일시스템을 못 찾으면 systemd 이전 단계 |
| init/systemd | 로컬 콘솔에서 systemctl --failed, journalctl -b -p err. 마운트·필수 서비스 오류의 첫 발생 시점을 확인 |
| 사용자 서비스 | ssh/agent 서비스 상태와 journalctl -u ssh -b, ss -ltnp 확인. 서비스가 떠도 포트가 없으면 바인딩과 설정, 로컬에서만 열리면 네트워크 설정 순으로 확인 |

SSH 구성 반영 전 현재 관리 세션을 유지하고 sshd -t로 문법을 확인합니다. 실패하면 새 설정의 변경 범위를 확인하고 [변경 전 되돌리기 가이드](docs/rollback-before-change.md)에 따라 실습 컨테이너의 백업을 적용합니다. 단계별 증거는 [계정·ACL·방화벽 실행 기록](evidence/access-config.txt)과 [공식 앱 실행 기록](evidence/official-app.txt)에 있습니다.
사용자 그룹은 맡은 업무 단위로 지정하고 접근 승인은 필요한 때에만 유지합니다. 설정 환경 변수 파일은 읽기만 허용하고 키 파일 권한은 별도 ACL로 분리해 일반 사용자가 키를 읽거나 로그를 수정하는 상황을 제한합니다. UFW의 IPv6 설정과 출력은 IPv4와 별도로 확인합니다. 컨테이너 안의 규칙을 호스트 규칙으로 해석하지 않습니다. 적용 이후 거부 로그는 UFW와 SSH 로그 시각을 맞춰 확인하고 연결 거부인지 인증 거부인지 나눠 판정합니다. 운영 환경에서는 SSH 변경 전후의 같은 시간대 로그와 getent group, getfacl, ps -o user,pid,args의 출력도 보관합니다.
