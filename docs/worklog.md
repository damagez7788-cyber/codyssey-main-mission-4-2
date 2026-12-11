# 역할별 접근과 접속 설정 수행 내역

강준권 · 실제 전용 Docker 컨테이너에서 learner 일반 계정으로 수행. 관리 작업만 sudo를 사용했습니다. 변경 전 복구 계획은 rollback-before-change.md입니다.

| 항목 | 실제 확인 명령/근거 | 결과 |
|---|---|---|
| 일반 계정·그룹 분리 | whoami, id | learner, 역할 그룹 미포함 |
| 역할 3개/그룹 2개 | id agent-admin/dev/test | 공용 그룹 전원, 핵심 그룹 admin/dev 확인 |
| 제한 sudo | visudo -cf, admin sudo -n ufw status, sudo -n id | 문법 통과·status 허용·임의 id 거부 |
| 공용 디렉터리 | admin/dev 파일 쓰기·test cat | 쓰기·읽기 성공 |
| 테스터 ACL | test touch/append, getfacl | 새 파일 생성·기존 파일 수정 거부, 기본 ACL 확인 |
| 핵심 자료 제한 | test ls api_keys·log, stat | 접근 거부·핵심 그룹 권한 확인. 키 내용은 출력하지 않음 |
| 환경 유지 | sudo -iu agent-admin env | 4개 변수·절대 경로 확인 |
| SSH 기존 접속 보존 | 기존 연결의 OLD_SESSION_SURVIVED | 설정 변경 후 연결 유지 |
| 새 SSH 접속 | StrictHostKeyChecking=yes, 20022 whoami | learner 접속 성공 |
| 실제 SSH 설정 | sshd -t, sshd -T, ss | port 20022, root no, 비밀번호 인증 no, 리슨 확인 |
| UFW | ufw status verbose | active, 기본 inbound deny, 20022/15034 TCP 2개 포트만 IPv4/IPv6 허용 |
| 제공 앱 5단계·READY | 공식 ZIP·실제 앱 실행 | 실행 점검 5/5·Agent READY·0.0.0.0:15034·agent-admin 앱 프로세스 2개 확인. evidence/official-app.txt |

실제 작업 순서와 명령·표준 출력 원문은 evidence/access-config.txt입니다. 세부 출력 없이 체크표만 통과로 만들지 않았습니다. 방화벽을 켜기 전에 허용 규칙을 넣었고, SSH 적용 전 백업·문법 검사와 기존 접속을 확보했습니다. 키 값은 로그에 포함하지 않았음을 별도 검사했습니다.

UFW 선택·절대 경로·비밀값 비노출 이유는 README에서 설명합니다. 설명 초안은 AI 지원을 받았으며 준짱의 구두 설명 연습은 별도입니다. 공식 원본과 설치본의 SHA-256이 일치합니다. 코드와 바이너리는 수정하지 않았습니다. 로컬 실습 검증을 마쳤고 코디세이 공식 제출과 준짱의 설명 연습은 별도입니다.

컨테이너가 중지되었다 다시 시작되면 sshd·UFW·cron의 실행 상태도 다시 확인해야 합니다. 계정·설정 파일은 보존되지만 서비스가 자동 실행된다고 가정하지 않습니다.

## 공식 앱 추가 검증 (2026-12-11)

공식 홈페이지에서 ZIP을 내려받아 제공 x86 실행 파일을 일반 역할 계정으로 실행했습니다. 실제 부팅 점검 5단계 통과, READY, 프로세스 두 개(PID 41/42, 이후 재시작에 따라 변경), 지정 포트 리슨을 확인했습니다. 컨테이너 재시작 뒤 SSH 데몬과 UFW도 다시 켜고 설정·리슨을 확인했습니다. 출력 원문은 [official-app.txt](../evidence/official-app.txt)입니다.

검증 범위는 localhost에만 포트를 공개한 격리 컨테이너의 설정·계정·서비스입니다. 외부 인터넷에서의 차단·실제 운영 서버 보안·클라우드 보안 그룹 검증을 의미하지 않습니다. Linux 로그 시각은 UTC이며 한국시간은 9시간을 더합니다.
