# 03. 배포·저장 운영

제품 정책은 Notion의 `2026-10-20 · 프로젝트 방향 · 사용자 확정` 절을 따른다. 이 문서는 운영 준비 상태와 후속 결정 위치를 기록한다.

## 확인된 현재 상태

- Godot 4.7 프로젝트다. `export_presets.cfg`의 Windows x64 프리셋은 실행 파일과 게임 데이터를 ZIP으로 묶는다. macOS Playtest 프리셋은 Intel과 Apple Silicon에서 쓰는 로컬 검수용 앱을 만든다.
- CI 워크플로와 Steamworks App ID·클라우드 경로는 아직 설정되지 않았다.
- `src/app/main.gd`가 `src/integrations/saves/progress_store.gd`의 새 게임 백업·저장/로드를 조율한다. 기존 `user://backups/`와 `user://progress.cfg`를 유지하고 백업 실패 시 새 게임 진입을 막는다. Steam Cloud 연동과 계정별 저장 격리는 아직 없다.
- 게임 플레이 분석 수집·서버 작업 스케줄러·모바일 인증 연동은 확인되지 않았다. 현재 자동화 기획을 서버 백그라운드 잡 또는 오프라인 생산 승인으로 확대 해석하지 않는다.

## 로컬 패키지 만들기

Godot 4.7-stable의 편집기에서 내보내기 템플릿 관리자를 열어 Windows x86_64와 ICU Data를 설치한다. Mac 검수 환경에서는 macOS 템플릿도 설치한다. Godot 실행 파일이 PATH에 없으면 아래 `godot`을 실제 경로로 대체한다. [공식 릴리스](https://github.com/godotengine/godot-builds/releases/tag/4.7-stable) · [내보내기 안내](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_projects.html)

```sh
mkdir -p .godot/exports
godot --headless --editor --path . --import
godot --headless --path . --export-release "Windows x64" .godot/exports/BackstreetClicker-Windows-x64.zip
godot --headless --path . --export-release "macOS Playtest" .godot/exports/BackstreetClicker.app
```

Windows에서는 ZIP을 풀고 같은 폴더에 있는 `.exe`와 `.pck`를 함께 둔 상태에서 `.exe`를 실행한다. Mac에서는 로컬로 내보낸 `.app`을 연다. macOS 검수본은 ad-hoc 서명한다. 프리셋은 테스트·개발용 데이터와 임시 저장을 제외하며, 게임이 동적으로 불러오는 상품 그림과 번역을 포함한다. Windows 네이티브 실행과 Steam 설치·Cloud 동기화는 해당 환경에서 별도로 검증한다.

## 저장 경계

PC의 로컬 저장과 Steam Cloud 동기화, 모바일의 별도 계정·저장은 제품 방향상 분리된다. [Steam 공식 문서](https://partner.steamgames.com/doc/features/cloud)는 Auto-Cloud의 실행 전·종료 후 파일 동기화와 기기별 설정의 분리를 설명한다. 현재 코드에 맞는 우선 검토 후보이며, 연동 API·경로·충돌 상세는 기능 기획에서 정한다.

## 설정 공백·미확정

| 항목 | 상태 | 후속 확인 |
| --- | --- | --- |
| Godot 실행 파일·내보내기 템플릿 | 4.7-stable | 빌드할 컴퓨터에 같은 버전의 편집기와 대상 플랫폼 템플릿을 설치한다. |
| Steamworks·출시 환경 | setup gap | App ID·검증용 환경·배포 권한·저장 경로 설정 |
| 릴리스·업데이트·롤백 운영 | unresolved-after-asking | 사용자와 운영 담당·배포 절차 확정 |
| 로그·오류 관측·보존 | unresolved-after-asking | 분석 수집 제외 방침을 유지하며 진단 범위 결정 |
| 저장 호환·충돌·손상 복구 | deferred-to-feature-planning | 기존 데이터 보존을 검증하는 저장 기능 설계 |
| 모바일 저장 제공자 | unresolved-after-asking | 후속 모바일 계정·저장 기획 전에 제공자 결정 |
| 판매 가격 | unresolved-after-asking | 게임 판매 가격 확정; 인앱결제 도입으로 추정하지 않음 |

## Linked Sources

| Source | Owns | Not covered | Evidence paths |
| --- | --- | --- | --- |
| [Notion](https://app.notion.com/p/3fcb6b9ead24800aa7bce8a1e1b045de) | 출시·저장·과금 범위 SSOT | Steamworks 실제 설정 | PRODUCT.md, project.godot |
| [README.md](../README.md) | 로컬 저장·백업 사용 안내 | 클라우드·배포 절차 | src/app/main.gd, src/game/game_session.gd, README.md |
