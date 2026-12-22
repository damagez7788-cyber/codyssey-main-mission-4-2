# 역할별 접근과 서버 문단속

강준권 · 본과정 4-2.
4-1의 전용 컨테이너를 유지하며 learner 일반 계정으로 configure.sh를 실행합니다. 관리자 작업만 sudo를 사용합니다. 실행 전에 docs/rollback-before-change.md를 작성했습니다.

configure.sh는 컨테이너 표시·일반 계정을 검사하고 실습용 시험 값은 LAB_TEST_VALUE 환경변수로만 받아 기록에서 제외합니다. 그룹은 agent-common(세 계정), agent-core(admin/dev)이고 learner는 두 그룹에 넣지 않습니다. upload_files는 공용 rwx, agent-test만 ACL·기본 ACL로 읽기/통과만 허용합니다. api_keys·로그는 핵심 그룹만 접근하고 secret.key는 핵심 그룹까지 권한을 좁힙니다.

UFW는 컨테이너에서 적용·점검하기 쉽고 필요한 두 포트만 표현하기 쉬워 선택했습니다. SSH 변경 전에 포트 허용·백업·문법 검사를 하고 기존 연결을 유지한 채 새 20022 연결로 확인합니다. root 원격 로그인은 차단합니다. 실습용 SSH 키는 컨테이너 안에만 만들고 개인키를 결과물에 복사하지 않습니다. 방화벽·접속 정책은 호스트와 기존 업무 서버에 적용하지 않습니다.

AGENT_HOME=/srv/agent-app, AGENT_PORT=15034, UPLOAD_DIR과 KEY_PATH는 그 아래 upload_files/api_keys 디렉터리입니다. /etc/profile.d/agent-env.sh로 새 로그인 셸에 유지합니다. 절대 경로를 쓰면 실행 위치·사용자 홈에 따라 다른 파일을 읽는 문제를 줄일 수 있습니다. 키 값은 인증 자료이므로 내용 대신 파일 존재·권한·접근 거부만 기록합니다.

공식 자료: 코디세이 이 미션의 **서버문단속_제공자료.zip**. 일반 계정으로 제공 바이너리를 원본 그대로 실행해야 하므로 임의 앱으로 대체하지 않습니다. start_agent.sh는 아키텍처에 맞는 공식 파일이 있을 때만 설치합니다. 원본·설치 파일 SHA256을 비교하고 부팅 출력 5단계 OK, Agent READY, 0.0.0.0:15034, agent-admin 소유 앱 프로세스 2개를 별도로 확인합니다.

## 과제 목표와 확인 위치

**서버에 들어오는 길과 자료 접근 권한** · 인용문은 코디세이의 과제 목표 원문입니다.

격리된 실습 서버에서 접속 경로, 계정별 파일 접근, 앱 실행 조건을 나누어 확인했습니다. 아래 기록은 실습 컨테이너의 설정과 결과입니다.

### 1. SSH 포트를 바꾸고 관리자 직접 접속을 막은 이유

> SSH 포트 변경과 root 원격 접속 차단이 왜 기본 보안에 해당하는지 설명할 수 있다.

**쉽게 이해하기**

포트는 한 컴퓨터 안에서 어떤 프로그램이 연결을 받을지 구분하는 번호입니다. 접속 번호 변경과 최고 관리자인 root의 직접 로그인 차단은 목적이 다릅니다. 번호를 바꿔도 사용자 인증은 필요합니다.

**구현 원리**

**SSH**는 멀리 있는 컴퓨터에서 명령을 실행하는 접속 방식입니다. 기본 포트 22를 20022로 바꾸면 기본 번호만 찾는 자동 접속 시도를 줄일 수 있습니다. 포트 번호는 알아낼 수 있으므로 관리자 직접 로그인과 비밀번호 인증도 차단하고 일반 계정의 키 인증을 사용했습니다.

**예시와 확인 방법**

새 포트 허용 규칙을 먼저 준비하고 설정 문법을 검사했습니다. 변경 후 접속 기록과 실제 적용 설정에서 `port 20022`, `permitrootlogin no`, `passwordauthentication no` 세 줄을 확인합니다.

**관련 소스코드**

- [접속 변경과 검사 · `configure.sh` 59~72줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/configure.sh#L59-L72)
- [적용된 SSH 설정 · `evidence/access-config.txt` 188~196줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/evidence/access-config.txt#L188-L196)

### 2. 방화벽에서 필요한 통신만 허용하는 방법

> 필요한 포트만 허용하는 방화벽 정책을 구성하고 검증하는 방법을 설명할 수 있다.

**쉽게 이해하기**

방화벽은 어떤 연결을 들여보낼지 결정합니다. 허용한 연결이 성공하는지와 허용하지 않은 연결이 막히는지 양쪽을 시험해야 규칙이 의도대로 동작하는지 알 수 있습니다.

**구현 원리**

**방화벽**은 네트워크 통신을 조건에 따라 통과시키거나 막습니다. 들어오는 요청은 기본적으로 거부하고, 관리용 SSH 20022와 앱이 사용하는 15034만 TCP로 허용했습니다. 새 관리 경로를 먼저 열어 두어 전환 중 접속이 끊기는 위험을 줄였습니다.

**예시와 확인 방법**

`ufw status verbose` 결과에서 방화벽이 `active`인지, 기본 수신 정책이 거부인지, 허용 목록의 두 포트가 예상과 일치하는지 확인합니다. 방화벽의 허용과 앱이 실제로 포트를 열고 있는지는 각각 검사합니다.

**관련 소스코드**

- [방화벽 규칙 · `configure.sh` 15~19줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/configure.sh#L15-L19)
- [적용된 허용 목록 · `evidence/access-config.txt` 204~214줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/evidence/access-config.txt#L204-L214)

### 3. 그룹과 접근 제어 목록으로 공유 범위를 구분하기

> 역할 기반 계정과 그룹으로 공용 자료 디렉토리(upload_files)와 보안 디렉토리를 나누고 그룹 권한만으로 구분되지 않는 경우에 접근 제어 목록을 쓰는 이유를 설명할 수 있다.

**쉽게 이해하기**

공유 파일을 올리는 사람 모두에게 인증키까지 보여 줄 이유는 없습니다. 공통 권한은 그룹으로 주고, 특정 계정에만 다른 권한이 필요하면 접근 제어 목록인 ACL로 따로 지정합니다.

**구현 원리**

공용 자료는 `upload_files`에, 키는 `api_keys`에 따로 두었습니다. 관리·개발 계정은 핵심 그룹에 속하고 테스트 계정은 공용 자료만 읽어야 합니다. 공용 그룹 전체에 쓰기를 허용하면 테스트 계정까지 쓸 수 있어, 특정 사용자에게 다른 규칙을 주는 **접근 제어 목록(ACL)**을 적용했습니다.

**예시와 확인 방법**

테스트 계정으로 기존 파일은 읽을 수 있지만 새 파일 생성과 수정, 키·로그 폴더 접근은 거절됩니다. 기본 ACL은 새 파일에도 이어집니다. `getfacl`에서 테스트 계정의 항목과 실제 적용 권한을 비교합니다.

**관련 소스코드**

- [그룹·폴더·ACL 지정 · `configure.sh` 20~33줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/configure.sh#L20-L33)
- [실제 허용과 거부 · `evidence/access-config.txt` 74~119줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/evidence/access-config.txt#L74-L119)
- [새 파일에 이어진 권한 · `evidence/access-config.txt` 124~143줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/evidence/access-config.txt#L124-L143)

### 4. 환경변수로 실행 조건을 일정하게 유지하기

> 환경 변수로 실행 환경을 고정하는 이유와 검증 방법을 설명할 수 있다.

**쉽게 이해하기**

같은 앱을 다른 계정으로 켜도 같은 폴더와 포트를 쓰려면 실행 설정을 일정하게 전달해야 합니다. 설정에 적은 경로와 실제 프로그램이 사용하는 경로를 대조합니다.

**구현 원리**

**환경변수**는 실행할 프로그램에 설정값을 전달하는 방법입니다. 앱 설치 위치, 포트, 업로드 경로, 키 폴더를 이름으로 정해 두면 실행 장소가 바뀌어도 같은 설정을 읽을 수 있습니다. 키를 찾는 경로와 키의 실제 값은 따로 관리합니다.

**예시와 확인 방법**

새 로그인 환경에서 `AGENT_PORT`가 15034인지 확인합니다. 시작 스크립트가 환경 설정 파일을 읽어 일반 계정에 전달하는 부분과 실제 앱이 연 포트 번호를 비교합니다.

**관련 소스코드**

- [환경 설정과 재조회 · `configure.sh` 40~42줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/configure.sh#L40-L42)
- [실행 시 전달 · `start_agent.sh` 5~12줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/start_agent.sh#L5-L12)
- [로그인 환경 출력 · `evidence/access-config.txt` 64~71줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/evidence/access-config.txt#L64-L71)

### 5. 일반 계정으로 앱을 실행하기 위한 조건

> 애플리케이션이 일반 계정 권한으로 실행되는 데 필요한 조건을 설명할 수 있다.

**쉽게 이해하기**

앱을 일반 사용자로 켠 뒤 파일 하나가 저장되기까지 필요한 권한을 역으로 따라갑니다. 앱 실행, 경로 통과, 설정 읽기, 결과 쓰기 중 어느 단계가 막히는지 알 수 있습니다.

**구현 원리**

앱이 사용할 계정에는 실행 파일을 읽고 실행할 권한, 상위 폴더를 통과할 권한, 필요한 키를 읽고 로그와 업로드 파일을 쓸 권한이 필요합니다. 설치할 때와 앱을 실행할 때 필요한 권한을 나누고 앱은 `agent-admin`으로 시작했습니다.

**예시와 확인 방법**

실행 기록에서 `Agent READY`를 찾고 바로 아래의 프로세스 번호와 `LISTEN` 상태의 15034 포트를 확인합니다. 준비 문구와 실제 프로세스·통신 상태를 함께 봐야 앱이 요청을 받을 준비를 마쳤는지 판단할 수 있습니다.

**관련 소스코드**

- [실행 파일 설치와 계정 선택 · `start_agent.sh` 6~13줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/start_agent.sh#L6-L13)
- [앱 준비·프로세스·포트 · `evidence/official-app.txt` 60~70줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-2/blob/main/evidence/official-app.txt#L60-L70)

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
