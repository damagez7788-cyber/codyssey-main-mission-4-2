# 역할별 접근과 서버 문단속

강준권 · 본과정 4-2 · 작성·실행 지원: 루미짱(Codex).
4-1의 전용 컨테이너를 유지하며 learner 일반 계정으로 configure.sh를 실행합니다. 관리자 작업만 sudo를 사용합니다. 실행 전에 docs/rollback-before-change.md를 작성했습니다.

configure.sh는 컨테이너 표시·일반 계정을 검사하고 실습용 시험 값은 LAB_TEST_VALUE 환경변수로만 받아 기록에서 제외합니다. 그룹은 agent-common(세 계정), agent-core(admin/dev)이고 learner는 두 그룹에 넣지 않습니다. upload_files는 공용 rwx, agent-test만 ACL·기본 ACL로 읽기/통과만 허용합니다. api_keys·로그는 핵심 그룹만 접근하고 secret.key는 핵심 그룹까지 권한을 좁힙니다.

UFW는 컨테이너에서 적용·점검하기 쉽고 필요한 두 포트만 표현하기 쉬워 선택했습니다. SSH 변경 전에 포트 허용·백업·문법 검사를 하고 기존 연결을 유지한 채 새 20022 연결로 확인합니다. root 원격 로그인은 차단합니다. 실습용 SSH 키는 컨테이너 안에만 만들고 개인키를 결과물에 복사하지 않습니다. 방화벽·접속 정책은 호스트와 기존 업무 서버에 적용하지 않습니다.

AGENT_HOME=/srv/agent-app, AGENT_PORT=15034, UPLOAD_DIR과 KEY_PATH는 그 아래 upload_files/api_keys 디렉터리입니다. /etc/profile.d/agent-env.sh로 새 로그인 셸에 유지합니다. 절대 경로를 쓰면 실행 위치·사용자 홈에 따라 다른 파일을 읽는 문제를 줄일 수 있습니다. 키 값은 인증 자료이므로 내용 대신 파일 존재·권한·접근 거부만 기록합니다.

공식 자료: 코디세이 이 미션의 **서버문단속_제공자료.zip**. 일반 계정으로 제공 바이너리를 원본 그대로 실행해야 하므로 임의 앱으로 대체하지 않습니다. start_agent.sh는 아키텍처에 맞는 공식 파일이 있을 때만 설치합니다. 원본·설치 파일 SHA256을 비교하고 부팅 출력 5단계 OK, Agent READY, 0.0.0.0:15034, agent-admin 소유 앱 프로세스 2개를 별도로 확인합니다.

```sh
docker cp configure.sh codyssey-main-linux-20261211:/opt/codyssey/configure.sh
docker exec -u learner -e LAB_TEST_VALUE codyssey-main-linux-20261211 bash /opt/codyssey/configure.sh
```

첫 줄은 이 설정 스크립트를 지정 컨테이너 안에 복사하고, 둘째는 호스트 환경변수의 실습용 값만 전달해 일반 계정으로 실행합니다. 값 자체를 명령·로그에 적지 마세요. `id`는 소속, `getfacl`은 계정별 추가 권한, `ss`는 실제 수신 포트, `sshd -T`는 적용 설정입니다. expected denied는 의도한 거부이며 ACCESS_CONFIGURATION_CHECKS_PASSED는 설정 검사의 종료 표시입니다. 이 표시는 Agent READY 확인까지 대신하지 않습니다.

실제 수행 내역·체크리스트는 docs/worklog.md와 evidence에 기록합니다. 공식 ZIP과 실제 앱 실행 검증을 완료했으며, 제출·설명 연습과 구분합니다. 코디세이 공식 평가 요청은 별도 단계입니다.

## 공식 프로그램 실행 확인

2026-12-11 공식 ZIP을 받아 부팅 점검 5/5, Agent READY, 일반 계정 프로세스 2개, 0.0.0.0:15034 리슨과 SSH/UFW 실행 상태를 검증했습니다. [실제 출력](evidence/official-app.txt) · [수행 내역](docs/worklog.md). 원본 바이너리는 provided/에 보존하며 Git에서 제외합니다. 공식 앱 코드를 수정하거나 대체하지 않았습니다. 여기까지는 격리 컨테이너 실습이며 외부 운영 환경의 보안 인증이 아닙니다.
