# 8개 장소 공통 HUD와 자판기 조작

## 범위와 결정

- user-confirmed · 동일한 플레이의 HUD, UI와 조작은 장소와 무관하게 통일한다. 구현 전에 시안을 먼저 제시한다. 불필요한 안내 문구는 추가하지 않는다.
- repo-evidenced · 1·2의 지갑, 목표 줄, 가방·시설, 일시정지와 기기 조작이 기준이다. 3~8은 stage_view.gd에서 제목·선반·가격·구매를 다시 표시한다. 공통 원본은 Penpot cd444aaf-0d8c-801b-8008-cda246e18650과 src/shared/ui/themes/play_theme.tres, src/shared/ui/icons/hud_buttons, src/features/quests/hud_row_design.tscn, src/features/play/effects/coin_slot_plate.svg다.
- user-confirmed · 선반 선택 표시와 목표 줄의 내용, 일시 동작 위치는 공통 HUD 시안을 기준으로 한다. 차단 결정 0건. 시안 제시 후 통합 구현 승인 완료.
- preserve-current-behavior · 수색·강화·자동화·연속 구매·보상·장소 해금, 상품·포장, 주문 순서·추천·교환·확률·비용, 저장 호환과 엔딩을 유지한다. 수치와 상태 판정은 src/data/stage_catalog.gd, src/game/progression/stage_rules.gd, src/game/game_session.gd에 남긴다.
- extension-boundary · 기존 목표 줄과 기기 입력에 장소별 상태를 연결한다. 별도 UI 체계나 재화 처리 경로를 만들지 않는다. deferred 없음. out-of-scope · 신규 콘텐츠, 배경 교체, 경제 변경, 외부 배포·푸시.

## 구현 및 검증

G는 /Applications/Godot.app/Contents/MacOS/Godot이다. 아래 각 검사는 `"$G" --headless --path . --script res://tests/features/<이름>_test.gd`로 실행한다.

- [x] 기존 8개 장소 캡처와 같은 구도의 시안 비교, 축제장 두 선반 선택·결제·진열 예시 확인. 시안은 구현 전 검토용이다.
- [x] owner-found · src/features/play/play.gd의 _change_stage와 _refresh_ui, vending_machine.tscn, parking_view.gd, stage_view.gd의 enter·rebuild, effects/machine_controls_art.gd에서 공통 기기와 투입구를 사용한다. src/features/facilities/effects/customer_flow.gd의 행인 표시 순서를 통일한다. 플레이어가 장소를 왕복해도 같은 위치에서 수색·구매한다. 선반은 선택만 하고 결제 불가 시 기존 비활성·잔고 부족 표시를 쓴다. purchase_area, parking, coin_effect, drink_dispense, campaign 검사로 중복 결제와 겹침을 막는다.
- [x] owner-found · src/features/quests/quest_hud.gd의 refresh와 hud_row_design.tscn, play.gd 및 stage_view.gd의 rebuild·select·_local_action 연결. 한 줄에 퀘스트와 도장, 발행·취향·주문·진열의 현재 상태를 표시한다. 주문 선택·추천·좌우 배치·영업은 필요할 때만 연다. 기존 보상 클릭, 완료 후 이동, 연타 시 다음 주문 오입력 방지를 quest_screen, localization, campaign에서 확인한다.
- [x] owner-found · stage_view.gd의 _collection_actions·show_collection과 play.gd의 _on_shop_button_pressed에서 테마 선택, 배출 후 진열, 가방에서 재진입·교환·기념품 배치까지 제공한다. 조건 미충족·중복·이미 완료된 조작을 막는다. tests/features/campaign_test.gd의 기존 패널 의존 클릭을 실제 입력으로 바꾸고 campaign, campaign_playthrough, menu로 저장 복구와 엔딩을 확인한다.
- [x] Godot 4.7 `"$G" --headless --editor --path . --import`, `"$G" --headless --editor --path . --quit`, docs/05-quality-rules.md의 회귀 및 `git diff --check` 통과. 1280×720과 1920×1080에서 campaign_test.gd를 렌더링하고 8곳의 HUD 고정, 마우스·키보드 초점, 손님과 시설 간섭 및 모션 감소를 검수한다.
- [x] 검증한 범위만 Penpot 편집 가능 공통 원본과 장소별 보드에 반영하고 DESIGN.md, design/README.md, docs/07-codebase-guide.md의 변경된 안내를 맞춘다. 연결 불가 시 미동기화 내역을 남긴다. 로컬 main에 반영한다.

## 확인 결과

- 이전에는 주차장 진입 시 공통 목표가 사라졌다. 8개 장소가 목표와 결제부를 공유하며 구매·수색의 입력 위치가 왕복 후에도 유지된다.
- 야시장 비활성 투입구의 초점 탈취와 강변 직후 완구점 화면에 남던 동전을 재현했다. 입력 및 장소 이동 회귀 검사로 보호한다. 중복 교환의 잔액·보유량과 진열장 복귀도 검사한다.
- Penpot 01의 편집 가능 결제부 원본 6791ee97-44a2-80ee-8009-15e910703c51을 첫 골목 관련 25개와 캠페인 13개 보드에 연결했다. 각 연결과 기준점, 축제장 내보내기에서 목표 아이콘과 결제 위치를 확인했다. 별도 수치·진행 규칙 변경은 없다.
