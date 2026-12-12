# 캠페인 플레이 QA 개선

기준은 7f940dc, 격리된 macOS 플레이와 campaign_playthrough_test.gd 두 완주 경로다. 기존 사용자 저장과 다른 작업은 건드리지 않는다.

## 범위와 근거

- D1 사용자 확정 · 활성 — 발견한 QA 문제를 개선한다. 첫 골목·주차장의 픽셀 톤과 기존 연속 결제, 가격식·도장·추첨·강화·45+30 지급, 목욕탕의 세 취향을 유지한다. 불필요한 안내나 대기를 추가하지 않는다.
- D2 원본 확인 · 활성 — Notion 3fcb6b9ead24800aa7bce8a1e1b045de에서 기존 완료 조건을 확인했다. Penpot cd444aaf-0d8c-801b-8008-cda246e18650, 01의 캠페인 보드, src/shared/ui/themes/play_theme.tres와 backstreet_theme.tres, stage_view.gd의 ActionButton·PrimaryButton·그림·테두리를 재사용한다.
- D3 사용자 확정 · 활성 — 강변에서 손님별 세 가지씩 여섯 조합을 맞춘다. 기존 영업 한 팀은 새 조합 세 건으로 인정한다.
- D4 사용자 확정 · 활성 — 둘째 주문부터 이전에 모은 맛 한 조각을 주문당 한 번 무료로 자동 반영한다. 소장 수량은 유지한다.
- D5 저장 호환 · 활성 — 기존 stage_items는 획득 누계다. stage_buys와 stage_spent는 유료 거래에만 반영한다. 이전 단계에서 열린 장소, 엔딩, 부분 주문과 지급 내역은 보존한다. 확장 경계는 기존 campaign 저장 필드와 정규화다.
- 범위 밖 — 새 상품 원화, 독립 시스템, Steam 배포·원격 반영. 4시간은 초회 플레이 목표이며 자동 검사 결과로 확정하지 않는다.

결정 잔여 0건. 계획서 공유 후 사용자가 두 추천안을 포함한 수정을 직접 지시했다.

## 실행 및 검증

G는 /Applications/Godot.app/Contents/MacOS/Godot 4.7, 검사 X는 G --headless --path . --script res://tests/features/X_test.gd다. 모든 경로는 로컬 플레이어가 열린 장소에서 실행한다. 일시정지, 모달, 미보유, 잔액 부족 시 진행·차감·지급은 없어야 한다. 아래 항목은 모두 기존 함수와 호출부 및 대응 회귀를 대조한 owner-found다. 새 게임 모듈과 별도 저장소는 만들지 않는다.

- [x] 야시장. src/features/play/stage_view.gd의 _fit_board와 rebuild가 구매와 다음 주문을 같은 위치에 놓는다. 주문 버튼과 결제 위치를 분리하고 src/features/play/play.gd의 _local_action·_buy_local → src/game/game_session.gd → src/game/progression/stage_rules.gd에서 판정한다. tests/features/campaign_test.gd의 실제 좌표 반복으로 주문 두 조각 결제 뒤 세 번째 클릭에서 선택·지출이 없는지 확인한다.
- [x] 강변. 현재 stage_rules.can_serve가 한 칸의 종류만 검사해 두 손님을 연속 완료한다. src/data/stage_catalog.gd와 stage_rules.gd에서 조합을 판정하고 stage_view.gd에 기존 메뉴 그림으로 보여준다. src/integrations/saves/progress_store.gd의 _load_campaign과 campaign 검사에서 이전 완료·중간 복원, 중복 영업과 보상 우회 차단을 확인한다.
- [x] 가림과 접지. src/features/play/play.gd의 _setup_facility_world·_refresh_stage_art, src/features/facilities/facility_world.gd와 effects/customer_flow.gd의 자동 시설, 행인, 드롭을 같은 바닥에 맞춘다. 행인보다 조작과 가격이 앞에 표시되어야 한다. facilities, customer_animation 검사와 양방향 보행 중 기본·모션 감소 화면 검수로 채취·매출·선택 유지 확인. Sol 검토에서 65px 일괄 이동 시 빈캔 클릭 하단과 다음 장소 버튼이 3px 겹칠 위험을 찾았다. 이동 전후 캔 가장자리를 눌러 이동 없이 한 번 수령하는지 확인한다.
- [x] 도감과 피규어 선택. stage_view.show_collection의 첫 초점만 지정돼 뒤쪽 버튼이 동작한다. 닫기 내부 순환과 play.gd의 차단·복귀, _highlight의 뽑기 대상 두 칸과 개별 진열 선택을 구분한다. campaign 검사에서 키보드 이탈과 진열·교환·엔딩 회귀를 확인한다.
- [x] 첫 목표. src/game/progression/quest_rules.gd의 first_coin 이름을 search_wins 조건과 맞는 기존 동전 발견 번역으로 교체한다. quest_screen, localization, purchase_area, search에서 꽝 이후 0/1과 성공 이후 1/1, 보상 불변 확인.
- [x] tests/features/campaign_playthrough_test.gd에서 두 경로의 구매·체류·잔액 부족·엔딩 이후 진행을 재검사한다. 주차장과 목욕탕은 기존 보유품·경로에 따른 편차를 분리한다. 기존 ‘동전 발견’과 ‘주문 완성’ 번역을 그대로 사용한다.
- [x] Notion과 PRODUCT.md, Penpot 편집 원본과 DESIGN.md·design/README.md, docs/07-codebase-guide.md의 해당 계약을 갱신하고 재조회한다. G --headless --editor --path . --import, tests/features 및 tests/integrations 전체, G --headless --editor --path . --quit, git diff --check, 실제 렌더 검수 후 로컬 main에 통합해 다시 검증한다.

## 사전 검증

- 변경 전 G의 campaign_playthrough 검사를 다시 실행했다. 수동 경로 11,729초, 자동 시설 경로 10,506초이고 두 경로 모두 야시장 6회 유료 구매, 강변 추가 구매 0회다. 해당 수치는 수색·펀치가 진행된 시간이다.
- 기보유 맛을 다음 주문부터 한 조각씩 무료로 쓰는 안으로 주문 선택 8가지를 계산했다. 기존 두 선택을 각 주문에서 1·2로 표기하면 1→2→2는 4회 결제 14,000골드로 네 맛을 모은다. 2→1→2는 6회 결제 21,600골드다. 미리 모은 맛만 인정하고 같은 주문 첫 구매는 그 주문에서 무료 사용 대상에 넣지 않는 조건이다. 구현 전 계산값이다.

## 결과

- 야시장 연타로 다음 주문을 고르는 마우스·Enter 회귀, 도감 Tab 이탈, 보유분 처리, 다른 강변 조합 및 시설 접지 실패를 수정 전 재현했다. 수정 후 실제 입력과 호환 저장·진열·교환·엔딩을 검사했다. Sol이 시설 배치와 빈캔 가장자리 회귀를 담당했고 통합 후 다시 검증했다.
- Godot 4.7 가져오기·27개 스크립트·에디터 파싱 29건 통과. 1280×720 렌더로 자동 시설이 설치된 여섯 지역의 캠페인 흐름을 검사했다. macOS 1152×648 별도 저장에서 첫 목표 0/1 → 1/1, 창 닫기와 저장을 확인했다. 강제 --quit-after 8에서 발생한 리소스 잔류 경고는 일반 창 닫기에서는 재현되지 않았다. Windows ZIP의 exe와 pck는 무결성을 검사했고 Windows 기기 실행은 미검증이다.
- 자동 완주 두 경로는 각각 11,041초와 9,818초다. 주차장은 549초·518초, 목욕탕은 664초·1,212초로 이전과 같다. 야시장은 4회 유료 결제로 1,680초·1,369초, 강변은 6건의 조합과 현지 2회·1회 구매로 168초·80초다. 메뉴 판단과 조작을 뺀 수입 확보 시간이라 실제 초회 중앙값은 미검증이다.
- Notion의 두 장소와 첫 목표, Penpot 01의 조작판·강변 시설·두 칸 테마와 축제장 배치를 재조회했다. 현행 저장·초점·시설 회귀 경계는 docs/07-codebase-guide.md에 기록했다. 기존 규칙과 해당 검사로 재현되므로 별도 문제 해결 문서는 추가하지 않았다.
