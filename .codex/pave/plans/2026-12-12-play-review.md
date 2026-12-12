# 첫 골목·주차장 플레이 및 디자인 개선

대상은 2026-12-12 수정 리뷰 9개 항목이다. 첫 골목과 주차장의 구매·수집 경험을 맞추고, 기존 진행과 연속 입력을 보존한다. 승인 전에는 코드·테스트와 외부 원본을 수정하지 않는다.

## 결정 기록

- D1 · 사용자 확정 · 활성 — 주차장 수색·매출 강제 조건을 두지 않는다. 연속 결제를 유지한다. 5번째 구매 잠금과 11·61회 고정 완료 제안은 폐기한다.
- D2 · 사용자 확정 · 활성 — 첫 해금 수령 45골드, 두 번째 음료 유료 구매 직후 30골드를 자동 지급한다. 두 번째 구매를 먼저 했다면 수령 시 합계 75골드를 정산한다. 기존 수령자에게 소급 지급하지 않는다.
- D3 · 사용자 확정 · 활성 — 첫 골목과 같은 수동 해금·진열·추첨·강화·희귀 상품 첫 획득 구조로 주차장을 확장한다. 라면 9종과 고유 효과, 주차장 배경·본체, 공유 시설, 골드 이월과 가격식은 유지한다.
- D4 · 사용자 확정 · 활성 — 기존 픽셀 분위기와 어울리는 직접적인 조작 반응을 사용한다. 보충 설명·상시 발광·무관한 장식·중복 팝업을 추가하지 않는다.
- D5 · 사용자 확정 · 활성 — 주차장 전용 도장 1개를 유료 라면 구매마다 얻는다. 일반 추가 6종은 진열 순으로 5·8·10·12·15·10개, 골드 라면은 30개로 순서 없이 해금한다. 골드 라면은 기본 0.1%와 공유 멜론 소다 강화당 +1%p, 최대 10%다. 일반 8종 최대 강화와 골드 라면 해금을 모두 만족하면 다음 구매에서 100%다.
- 구현 경계 — 기존 구매 횟수로 이전 도장 수를 복원하고 이미 열린 자리에는 소급 비용을 매기지 않는다. 후보가 없고 어떤 상품도 열 수 없으면 첫 골목의 기존 복구 동작으로 최저 비용에 모자란 도장만 한 번 받는다. 골드 라면만 남아 추첨에서 빗나가면 첫 골목의 물과 같은 기본 상품인 계란 치킨을 지급한다. 해금·추첨·보상은 가방을 열거나 연출이 끝날 때 중복 적용되지 않는다. 초매운 대컵은 반복 획득한다.
- 제외 — 역 앞 가판대 플레이, 새 스테이지, 별도 튜토리얼, 신규 아트 스타일, 배포, 원격 push 및 PR. 25분은 측정용 초안이다.

## 기준과 근거

- 프로젝트 근거는 docs/04-design-rules.md, DESIGN.md, design/README.md다. src/shared/ui/themes/play_theme.tres:3–13의 상태·포커스, backstreet_theme.tres의 글자 역할, src/features/drinks/drink_screen.gd:223–273의 진열·선택과 상세, src/features/play/effects/drink_dispense_fx.gd:36–68의 배출을 재사용한다. assets/parking/cups.png 원화와 현행 백팩을 쓴다.
- [Chillquarium 수집 화면](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2276930/ss_88aa107f12cc17cc507ecc8eb3c94d76847b146d.1920x1080.jpg?t=1751390547)의 고정된 배열과 소장 여부 구별, [Tiny Vending Machines](https://store.steampowered.com/app/3595460/Tiny_Vending_Machines/)의 기계와 손님 행동, [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/give-a-clear-indication-that-interactive-elements-are-interactive/)의 조작부 식별 원칙을 참고한다. 외부 그래픽을 가져오지 않는다.
- owner-found — 구매 횟수·선택·추첨은 game_session.buy_ramen 및 drink_rules, 카탈로그의 RAMEN.DATA, 수령은 quest_rules.claim, 저장은 progress_store.write/load_into, 표시는 play._refresh_ui와 parking_view가 소유한다. 별도 원장을 만들지 않는다.
- 확인한 결함 — 진열된 세 음료 최대 강화 후 잔액이 충분해도 shop_button만 비활성화되고 가격이 남는다(play.gd:913–940). 통계의 전체 종수와 구매 수는 음료만 세고 음료 지출에는 라면도 포함한다(statistics_screen.gd:186–194, 239–266 및 game_session.gd:113–117). 획득 여부 배지가 해금 배열만 사용한다(drink_screen.gd:247–256).

## 구현과 검증

- [x] 승인 후 src/game/progression/quest_rules.gd, src/game/game_session.gd, src/game/progress_state.gd, src/integrations/saves/progress_store.gd에서 보상 시점을 나눈다. 기존 tests/features/quest_screen_test.gd와 tests/integrations/progress_store_test.gd로 순서 뒤바뀜, 중간 재시작, 구매 실패, 이전 저장, 통계 중복을 검증한다.
- [x] src/data/ramen_catalog.gd와 위 진행·저장 소유자, src/game/progression/drink_rules.gd의 기존 규칙을 활용해 주차장 수동 해금, 최대 강화 추첨 제외, 초매운 대컵 반복, 골드 라면 확정과 최초 완료를 연결한다. 이전 저장의 진열·수집·완료 기록을 보존한다. src/features/quests/quest_hud.gd의 기존 복구 수령 UI를 재사용하고 tests/features/parking_test.gd와 저장 회귀로 재료 부족·중복 해금·빈 후보·연속 구매·복귀를 확인한다.
- [x] src/features/play/play.gd, parking_view.gd, effects/coin_insert_fx.gd, effects/drink_dispense_fx.gd 및 src/features/drinks/drink_screen.gd에서 구매 후보 소진 시 가격과 투입등을 끄고 첫 획득 후에만 체크한다. 주차장 가방은 실제 진열 순서와 동일한 3×3 컵 선택과 기존 상세·해금 동작을 쓴다. 결제 가능 시 투입구 대비, 호버·키보드 초점·눌림, 선택한 컵·새 진열 칸·실제 배출을 구분한다. 구매별 컵을 가방에 넣고 골드 라면 첫 획득은 배출구에서 강조한다. tests/features/{purchase_area,drink_screen,drink_unlock_screen,drink_dispense,parking}_test.gd와 실제 렌더로 연타·모션 감소·리사이즈·ESC·스테이지 이동을 확인한다.
- [x] src/features/statistics/statistics_screen.gd 및 기존 진행·저장 소유자에서 양쪽 상품 합계, 자판기별 지출과 필터를 고친다. 이전 저장에 분리 근거가 없으면 금액을 지어내지 않는다. tests/features/statistics_test.gd에서 음료 104회와 라면 11회, 15+6종이 115회·21종인지 확인한다. 필요한 기존 조작명과 분류 명칭은 assets/i18n/{en,ja,zh_CN,zh_TW}.po에 반영한다.
- [x] 승인된 규칙은 Notion 기획 원문과 PRODUCT.md, 변경 화면은 Penpot 대상 파일 cd444aaf-0d8c-801b-8008-cda246e18650과 DESIGN.md·design/README.md에 동기화한다. 연결 불가 시 대상과 사유를 미동기화로 남긴다. docs/07-codebase-guide.md의 변경된 소유자·시험 경계만 갱신한다.
- [x] Godot 4.7 실행 파일 /Applications/Godot.app/Contents/MacOS/Godot으로 --headless --editor --path . --import, --headless --path . --script res://tests/... (위 검사와 AGENTS.md의 전체 회귀), --headless --editor --path . --quit 및 git diff --check를 실행한다. 별도 저장으로 1152×648과 1280×720에서 화면을 비교하고 구매 간격과 주차장 완료 조건을 검증한다. 변경 범위·중복·테마·저장 경계를 검토한 뒤 로컬 main에 병합한다.

## 검증 결과와 인수인계

- 사용자가 실행을 승인한 뒤 Sol이 첫 골목 보상 분할과 관련 저장·화면 테스트, 번역 네 파일을 담당했다. 전체 변경은 같은 작업 브랜치에서 함께 검증했다.
- 이전 자동 진열 재현 후 도장 차감·수령·연타·기존 저장·주차장 시작·이동·모션 감소·첫 획득 체크·통계 필터를 확인했다. Godot 4.7 임포트와 종료 검사, tests/features 및 tests/integrations의 25개 스크립트가 오류 없이 통과했다. git diff --check 통과. 기존 coin_insert_fx는 좌표와 실제 선반을 주입받아 코드 변경 없이 사용한다.
- 별도 저장에서 Metal 1152×648, 1280×720으로 가방·해금·골드 라면 배출·복귀를 검증했다. 한국어·영어·일본어·중국어 간체·번체에서 9종 상세와 해금 버튼 겹침을 검사했다.
- 구매 횟수 비교는 초기 도장 0개, 골드 100만, 멜론 소다 10강, 도장 부족 시 복구 수령, 각 경로 100회 조건이다. 진열 인덱스(0부터) 2→3→7→4→5→6→8 순은 중앙값 84회, 3→2→7→8→4→5→6 순은 52회, 2→3→4→7→5→6→8 순은 79회였다. 두 번째 경로는 47~86회였다. 실제 수색·시설 대기 시간을 포함한 25분 달성 여부는 미검증이다.
- 기획 원문 5곳을 갱신하고 재조회했다. 편집 가능한 Penpot 원본은 연결 세션이 없어 반영 대기 중이다. 파일 ID와 대상 화면은 design/README.md에 남겼다. PRODUCT.md, DESIGN.md, docs/07-codebase-guide.md에 규칙·저장·표현 책임을 갱신했다. 새 런타임 파일·이미지는 없다.
