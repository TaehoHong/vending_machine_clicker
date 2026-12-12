# 능력창의 지역별 자판기

2026-12-13 · 스테이지 자판기를 능력창에서도 사용한다. 추가 결정 0건.

- D1 · user-confirmed · 첫 골목은 현재 원화와 동작을 유지하고 주차장부터 축제장까지 간판·외형·진열창은 플레이 화면과 일치시킨다. 상세와 해금·요약 및 HUD의 공통 디자인은 유지한다.
- D2 · repo-evidenced · play.gd의 _refresh_stage_art는 배경만 drink_screen.set_stage에 전달한다. drink_design.tscn에 남은 첫 골목의 본체를 교체하지 않아 후속 지역에서도 빨간 본체가 나타난다. 새 원화·테마·장소별 복제 씬은 필요 없다.
- [x] owner-found · tests/features/campaign_test.gd에서 7곳의 본체 텍스처와 영역 및 15개 상품·입력·상태 표시 정렬, 첫 골목 복귀 검사. 기존 결함 재현.
- [x] owner-found · src/features/play/{play,stage_view}.gd에서 주차장을 포함한 활성 자판기·선반 경계를 src/features/drinks/drink_screen.gd에 공유한다. 원래 5열 3단 버튼과 선택·체크·잠금을 재사용한다. 능력창에서 시세나 결제 입력을 활성화하지 않는다. 경제·저장·상품·월드 화면 변경 제외.
- [x] Godot 4.7 편집기 파싱, campaign, parking, drink_screen, drink_unlock_screen, vending_display, localization 등 관련 회귀 검사. 1280×720과 1920×1080에서 실제 능력창·상세 간격과 왕복을 확인한다. git diff --check.
- [x] Penpot 01 편집 원본과 DESIGN.md, design/README.md 및 docs/07-codebase-guide.md 관련 안내를 동기화한다. 검증 후 로컬 main 통합, 원격 푸시 제외.

## 검증 기록

- 수정 전 campaign에서 주차장의 지역 본체 검사 실패를 재현했다. 수정 후 Godot 4.7 편집기 파싱과 docs/05-quality-rules.md의 27개 검사, git diff --check를 통과했다.
- 실제 1280×720과 1920×1080으로 campaign을 실행해 전체 지역의 상품 위치, 해금과 왕복 정렬을 확인했다. 첫 골목 복귀 시 기존 버튼 위치를 복원한다.
- parking_view는 stage_view를 상속해 별도 편집 없이 같은 본체와 진열 정보를 제공한다. 신규 게임 원화·씬은 추가하지 않았다. Penpot 01에서 지역별 능력창 7개의 본체, 진열 상품 15개, 잠금 13개를 확인했다. HUD 개선안은 별도 비교용으로 게임에 반영하지 않는다.
