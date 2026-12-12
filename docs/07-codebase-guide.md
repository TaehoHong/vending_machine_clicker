# 07. 코드 안내

2026-10-20 승인된 구조 전환의 실제 소스를 기준으로 갱신했다. 2026-10-28 Penpot 전체 화면 대조와 시설 구매·강화 동선을 반영했다. 폴더·책임·의존성은 [아키텍처](06-architecture.md), 작성 전/후 검사는 [개발 규칙](02-development-rules.md#코드-품질-필수-검사)를 따른다.

기획의 공통 용어는 [PRODUCT의 도메인 용어](../PRODUCT.md#도메인-용어)와 Notion 원문을 따른다. 상품은 음료·라면·잡지·피자·피규어를 포괄하고, 빈캔은 해금 재료다. 현재 `src/data/drink_catalog.gd`, `src/game/progression/drink_rules.gd`, `src/features/drinks/`와 `drink_*` 식별자는 첫 스테이지 음료 구현을 가리키며 게임 전체의 상품 범위를 뜻하지 않는다. 기존 저장 키·상품 인덱스는 호환 계약이므로 용어 정리만으로 바꾸지 않는다.

## 탐색 순서

관련 행의 근거 경로에 커밋·staged·unstaged 변경이 있는지 먼저 확인한다. 대상 소유자·직접 호출자/피호출자·공유 예시·테스트를 읽고 소유권이 없거나 모순될 때만 검색을 넓힌다. 예: 구매 가격은 `game_session.purchase` → `economy_rules.current_draw_price` → Play 구매 요청 → 구매/저장 테스트 순서로 확인한다. 예전 루트 game.gd·ui/ 경로에 새 기능을 만들지 않는다. 게임에 연결된 A HUD SVG는 `src/shared/ui/icons/hud_buttons/`에 있으며 연결 안내는 `design/hud-buttons/README.md`다.

BGM은 `src/app/main.gd`의 `background_music`이 소유하고 `assets/audio/neon_stroll_loop.wav`의 import 반복 설정을 사용한다. 메뉴→Play에서 재생기를 교체하지 않으며 `PROCESS_MODE_ALWAYS`로 ESC에서도 재생을 유지한다. 볼륨/음소거는 기존 Preferences의 Music/Master 버스가 소유한다. `menu_test.gd`는 실제 루프 경계·재생기 유지·pause 진행을, `settings_test.gd`는 Music 음소거·게인을 검증한다.

수색 클릭음은 `play.tscn`의 `SearchClick`이 `assets/audio/mixkit_arrow_whoosh_1491.wav`를 Effects 버스로 재생한다. `_on_earn_button_pressed`의 기존 차단/펀치 분기 이후에만 재생하며 최대 8개 중첩을 허용한다. 원본/라이선스는 `assets/audio/LICENSES.md`를 따른다. `search_test.gd`는 허용 입력·정보창/일시정지/펀치 차단을 보호하며, 오디오를 재생한 회귀는 종료 전 믹서 정리를 기다린다.

수색 성공음은 같은 씬의 `SearchCoin`이 `assets/audio/mixkit_coins_handling_1939.wav`를 Effects 버스로 단발 재생한다. `_on_earn_button_pressed`의 양수 결과 분기에서만 호출하고 펀치와 공유하는 `_show_coin_reward`에는 연결하지 않는다. `search_test.gd`는 진행/꽝/공유 연출의 무재생·성공 재생·차단/펀치 무재생을 확인한다.

일반 수색의 손과 먼지는 `effects/search_hint.gd`, 실제 보상의 동전·금액과 피버별 분기는 Play가 소유한다. `effects/coin_insert_fx.gd`는 진열등과 본체 반동을, `effects/drink_dispense_fx.gd`는 배출구 착지와 열린 백팩까지의 병 이동을 그린다. Play가 구매별 완료와 가방 상태를 연결한다. 효과음은 Effects 버스에서 재생한다. 퀘스트의 `reward_fx.gd`는 실제 받기 버튼 위치와 지갑 아이콘을 입력으로 받는다.

펀치 타격음은 `play.tscn`의 `PunchHit`이 `assets/audio/mixkit_soft_quick_punch_2151.wav`를 Effects 버스로 단발 재생한다. `_on_punch_button_pressed`의 피버/모달/pause 차단 검사 뒤에만 호출하므로 꽝도 재생하고 일반 구매·수색은 재생하지 않는다. 기존 SearchClick과 동일한 최대 8중첩·기본 게인을 사용한다. `punch_fever_test.gd`가 실제 자판기 영역 타격·꽝 재생과 비피버/차단 무재생을 보호한다. 원본 24비트 WAV는 Godot 호환 16비트 PCM으로 변환하며 출처는 audio/LICENSES.md를 따른다.

꽝 효과음은 `play.tscn`의 `MissResult`가 `assets/audio/mixkit_losing_bleeps_2026.wav`를 Effects 버스에서 80% 선형 게인으로 단발 재생한다. Play 수색/펀치 입력의 `earned == 0` 분기에만 연결하고 `_show_empty_search`는 시각 표현만 소유한다. 기존 search_test/punch_fever_test가 진행/성공/공유 그림 호출 무재생·각 피버의 꽝 재생·차단 무재생을 보호한다. 원본 PCM은 수정하지 않고 반복·정규화·트림·압축을 끈다.

## 모듈 맵

| 영역 | 경로·진입점 | 책임·호출 방향 | 관련 검증 | Evidence paths |
| --- | --- | --- | --- | --- |
| 실행·연결 | src/app/main.tscn, main.gd `_ready`, `_start_game`, `_save_game` | 메뉴·Play·세션·저장 생성/연결, 백업·저장 결과 처리, 앱 수명의 BackgroundMusic 한 개를 Music 버스에서 연속 재생. 창 닫기는 Play.request_quit의 저장 확인을 거쳐 _quit_game에서 음악 정리 | menu_test.gd | project.godot, src/app/ |
| 메뉴 | src/features/main_menu/main_menu.tscn, main_menu.gd `_text_action`, `update_save_status` | 고정 3행 글자 메뉴, 저장 유무에 따른 비활성·초기/복귀 포커스, 시작/종료 signal·백업 재시도 | menu_test.gd | src/features/main_menu/, src/app/main.gd |
| 실제 진행 | src/game/game_session.gd, progress_state.gd | 구매·수색·해금·퀘스트·피버 상태 변경; UI/I/O 없음 | gameplay, purchase_price, search, search_fever, punch_fever | src/game/, src/features/play/play.gd |
| 플레이 공통 결제·수색 | src/features/play/play.gd, vending_machine.tscn, effects/machine_controls_art.gd | _refresh_stage_art가 동일한 ControlsArt와 LCD를 현재 본체에 연결한다. _position_coin_slot은 고정 입력 영역, _refresh_ui는 실제 가격과 활성 상태를 갱신한다. 선반은 선택과 결제 입력을 모두 받지 않는다. | purchase_area, parking, campaign | src/features/play/, tests/features/campaign_test.gd |
| 가판대~축제장 | src/data/stage_catalog.gd, src/game/progression/stage_rules.gd, game_session.change_stage·purchase_stage·unlock_stage_item·confirm_stage, src/features/play/stage_view.gd | SHELVES의 진열 칸과 저장 상품 번호를 구분한다. texture(item, place)는 LOCAL_ART를 기준으로 기존 포장을 읽고 100번부터 extra_goods.svg를 사용한다. stage_rules가 이동·현지 추첨·구매를 맡고 play.gd가 결제·배출·확인·저장을 연결한다. 가방은 drink_screen.gd, 진열은 stage_view.gd가 담당한다. | campaign, campaign_playthrough, statistics, localization | src/data/stage_catalog.gd, src/game/, src/features/play/, src/features/drinks/, src/integrations/saves/progress_store.gd, assets/stages/ |
| 계산·상품 규칙 | src/game/economy/economy_rules.gd, progression/drink_rules.gd, search/search_rules.gd | 세션 상태를 읽는 가격·보너스·상품·클릭·기간 계산 | purchase_price, expanded_skills, search_fever | src/game/, src/data/drink_catalog.gd |
| Play 표현 | src/features/play/play.tscn, play.gd `_on_shop_button_pressed`, `_finish_action`, `_process` | 입력 차단·세션 호출·화면 갱신·저장 요청·연출 | gameplay, purchase_area, coin_effect, drink_dispense | src/features/play/, src/app/main.gd |
| 음료·능력 화면 | src/features/drinks/drink_screen.tscn, drink_screen.gd `select_drink`, `update_state` | play._refresh_stage_art → stage_view.catalog_art → drink_screen.set_stage로 현지 본체·선반의 표시 정보를 전달한다. _layout_cabinet에서 상품과 버튼·상태를 같은 영역으로 변환한다. 해금은 signal → Play → 세션 | drink_screen, drink_unlock_screen, vending_display, campaign | src/features/drinks/, src/features/play/play.gd |
| 퀘스트 표현 | src/features/quests/quest_hud.gd, hud_row_design.tscn, reward_fx.gd | 세션이 정한 현재 목표 1개와 실제 골드·빈캔 수령을 표시한다. 조건부 복구·실습·주차장 이후의 현지 도장과 해금·획득 목표도 오른쪽 위 같은 행을 사용한다. | quest_screen_test.gd, parking_test.gd, campaign_test.gd | src/features/quests/, src/features/play/play.gd, src/game/progression/quest_rules.gd |
| 시설 규칙·저장 | src/game/automation/facility_rules.gd, game_session.gd | 첫 골목 해금·구매·강화·생산·드롭·수집, progress_store 정규화 | facility_rules_test.gd | src/game/automation/, src/integrations/saves/, tests/integrations/ |
| 시설 표현 | src/features/facilities/facility_world.gd, facilities_screen.gd, effects/customer_flow.gd, customer_animation.gd, customer_frames.tres | 승인된 목록→시설별 강화 상세의 재화 HUD·현재/다음 값·단계·비용·부족/최대/조건 표시, 미리보기·손님 프레임·독립 골드 연출; 지급은 세션의 금액 한정 수령 | facilities_test.gd, customer_animation_test.gd | src/features/facilities/, src/features/play/play.gd |
| 기기 설정 | src/features/settings/, src/integrations/settings/preferences_store.gd | 원본 패널·슬라이더, settings.cfg 저장·오디오·창 모드·로케일 | settings_test.gd | project.godot, src/features/settings/, src/integrations/settings/ |
| 원본 UI 연결 | src/shared/ui/design_view.gd | penpot_name 조회, Frame family/state 메타에 따른 네이티브 원본·같은 family의 상태 SVG 전환, 루트 크기별 fit(1152×648/1280×720)·176×64 버튼 바깥 6px 여백 | menu, drink_screen, facilities, settings | src/shared/ui/, src/features/ |
| 누적 통계 | game_session.stats, automation/facility_rules.gd, progress_store.gd; features/statistics/statistics_screen.gd | 수입은 실제 지급, 지출은 성공 거래에 집계한다. 여덟 장소의 획득 종수는 상품별로 한 번, 구매와 지출은 결제 장소별로 센다. stage_items는 장소별 누적 수량이며 과거 교환 차감은 local_count에서만 처리한다. spent_products는 전체 상품, spent_ramen은 주차장 지출이며 -1은 분리할 수 없는 이전 저장이다. 일시정지 메뉴가 세션을 통계 화면에 주입한다. | statistics_test.gd, progress_store_test.gd | src/game/, src/integrations/saves/, src/features/pause/, src/features/statistics/ |
| 일시정지 | src/features/pause/pause_menu.tscn, pause_menu.gd `set_open`, `show_quit_failure` | ESC·포커스·pause, 저장/종료/ESC signal → Play | menu, punch_fever | src/features/pause/, src/features/play/play.gd |
| 시각 효과 | src/features/play/effects/ | 세션의 결과를 표현, 별도 보상 지급 안 함 | coin_effect, drink_dispense, search_fever, punch_fever | src/features/play/effects/, src/features/play/play.gd |
| 저장·호환 | src/integrations/saves/progress_store.gd `write`, `load_into`, `exists`, `backup` | 기존 ConfigFile 형식·정규화·검사·백업 | menu, purchase_price, progress_store | src/integrations/saves/, src/app/main.gd |
| 카탈로그·에셋 | src/data/drink_catalog.gd.DATA, assets/ | 단일 상품 정의와 이미지/폰트; key·인덱스는 저장 계약 | vending_display | src/data/, assets/ |
| 공유 UI·표시 | src/shared/ui/themes/, icons/, pixel_button.gd, cursor_theme.gd; src/shared/formatting/amount_format.gd | A 공통 외형·Button 상태 전환·커서·금액 표시 | drink_screen, purchase_price, punch_fever | src/shared/, project.godot |
| 개발 생성 | tools/build_scenes.py | 단일 런타임 카탈로그와 디자인 토큰을 읽어 임시 미리보기만 출력 | Python parse·미리보기 출력 검사 | tools/, src/data/drink_catalog.gd |

테스트 이름은 아래의 `tests/features/<이름>_test.gd` 기준이며 저장 전용은 `tests/integrations/progress_store_test.gd`다. skills 계열 파일 이름은 기존 회귀의 식별자이며 현재 UI를 스킬트리로 정의하는 근거가 아니다.

## 공유 소유자·정규 예시

| 찾는 기능 | 소유자·사용 예시 | 계약 |
| --- | --- | --- |
| 진행 변경 | `game_session.purchase`, `search`, `punch`, `unlock`, `claim_quest`; Play 호출 | 실제 잔액·획득·해금은 세션 하나에만 존재 |
| 가격·보상 | `economy_rules.current_draw_price`, `calculate_reward`; 세션 경유 | 가격 2% 증가·최종 정수 처리·피버 곱을 UI에서 복제하지 않음 |
| 퀘스트 진행·수령 | game_session.quest_ids, quest_status, claim_quest, practice_hint, progression/quest_rules.gd | 새 게임 3단계·이전 2목표·후보 소진 시 부족한 빈캔 또는 도장 수령을 세션이 판정한다. 첫 해금 수령과 두 번째 유료 구매의 순서에 따라 claim과 on_drink_purchase가 보상을 정산한다. |
| 연속 구매·배출 | `game_session.purchase`, `finish_purchase`; `progress_state.pending_purchases`; Play `_start_purchase_effect`, `_finish_purchase_effect` | 결제·지급·저장은 즉시, 구매 ID별 FX/tween을 즉시 병렬 시작하고 해당 결과만 완료. finish_purchase는 queued_search_fevers/queued_punch_fevers에 횟수를 모아 pending_purchases가 비면 수색 시간을 추가하고 수색 종료 후 펀치 시간을 적용한다. start_*_fever는 개수별 강화 시간을 남은 시간에 누적하며 advance가 큰 delta의 순차 전환/펀치 종료 1초 지연을 처리한다. purchase와 Play는 punch_purchase_delay 동안 차감/구매를 막고 지연 종료에 기존 버튼 상태를 갱신한다. 음료 획득 알림은 표시하지 않으며 ability_toast는 골드 부족 알림만 발생 순서대로 모두 표시. 구매 중 입력 허용, 모달·pause 유지. 구매/피버 대기·피버 시간·구매 지연은 저장하지 않으며 `inserting_coin`은 배출 대기 여부 조회만 담당 |
| 음료 해금·설명 | `game_session.unlock`, `drink_screen._refresh_selection`; `drink_catalog.DATA` | 세션이 비용 확인·단일 차감·기록을 소유한다. UI는 선택 강조와 잠금을 독립 표시하며 description → effect → 상태 순서로 읽는다. effect_heading이 있는 확률 효과는 카탈로그의 줄별 `금액 변화량` 텍스트를 마지막 공백에서 나눠 표시하며 계산 규칙을 재구현하지 않는다. |
| 음료 강화·추첨 | `drink_rules.enhancement_count`, `purchasable_drinks`, `draw_for_roll`; 세션 경유 | 원본 획득 수 보존·효과 상한·최대 강화 제외·피버 반복·황금 독립 확률·황금만 남았을 때 미당첨은 기본 물 |
| 주차장 해금·플레이 | game_session.parking_unlocked, acknowledge_parking, change_stage, purchase_stage; src/data/ramen_catalog.gd; src/features/play/parking_view.gd | 황금 획득 확인 뒤 지도 버튼을 표시한다. Play가 공통 조작을 연결하며 장소·구매·도장은 세션과 저장이 소유한다. 컵라면 카탈로그는 저장 문자열 키를 보존하고 ORDER에서 진열 순서를 정한다. 10번째 원화부터 assets/parking/extra_cups.svg를 읽는다. unlock_ramen이 진열 비용을 한 번 차감하고 stage_rules.candidates와 golden_chance가 후보·확률을 정한다. 멜론 보정은 drink_rules.melon_chance를 공유한다. 자동 진열 저장은 progress_store._load_parking에서 이전한다. 회귀는 parking_test.gd. |
| 저장·복구 | `progress_store.write`, `load_into`, `backup`; app 연결 | 기존 키·상품 인덱스·이전 저장 처리 보존. 시설 생산 remaining은 저장에서 제외하고 normalize에서 강화된 전체 주기로 재시작; 보유·강화·생산 보상·물품 소멸 시간은 유지. 보유·시설 미수령 골드는 10억 상한 없이 음이 아닌 64비트 정수 그대로 복원. Play._ready는 복원한 미수령액을 세션에서 한 번 수령하고 기존 앱 저장 연결로 잔액·미수령액을 함께 저장 |
| 금액 표기 | `amount_format.format_amount`, `format_gold`; Play `_refresh_ui`, `_show_wallet_tooltip` | 표기 축약은 실제 잔액·가격 계산에 적용하지 않으며 원본 툴팁에 정수 전체를 표시 |
| 공유 외형 | `play_theme.tres`의 Button·PixelHudButton·PrimaryButton·SecondaryButton·PixelIconButton·PlayHudButton·HudTitle·HudProgress·ActionButton·PricePlate·InfoPanel·InfoTitle·InfoBody·MenuPanel·MenuBody·MenuCaption; `drink_screen._panel`, `_label` | 기존 StyleBox·상태를 재사용, 화면별 새 테마 복제 금지. InfoPanel은 크림색 정보 카드, InfoTitle은 짙은 Cafe24, InfoBody는 외곽선 없는 Noto Sans KR 400 본문. 재화 HUD는 기존 PLAY_PANEL 유지. MenuPanel은 기존 pause_panel을 시설·설정·일시정지가 공유하며 MenuBody/MenuCaption은 밝은 Noto18/16·외곽선0이다. |
| 자판기·진열 외형 | `assets/penpot/da05d154-084a-817e-8008-d2e39ae48a00.png`; `play/vending_machine.tscn`, `main_menu/main_menu_design.tscn`, `drinks/drink_design.tscn` | 첫 골목의 세 씬은 같은 1024×1536 본체 PNG를 공유한다. 기존 빨간 덮개는 같은 이미지의 `Rect2(770, 960, 80, 140)`을 AtlasTexture/StyleBoxTexture로 참조하며 원화 크기·구역 변경 시 함께 확인한다. 기존 선반 접지 그림자는 알파 0.50을 사용한다. 음료·그림자 좌표와 잠금·선택 표시는 기존 소유자를 유지한다. vending_display·drink_screen·drink_unlock_screen·menu 회귀와 실제 기본/확대 렌더를 대조한다 |
| 공통 버튼 입력·피드백 | `shared/ui/pixel_button.gd`; MainMenu·Play·DrinkScreen·PauseMenu | 기본 Button이 입력·문구·포커스를 소유한다. 픽셀 프레임은 네이티브 상태와 같은 family SVG로 90/60/100ms 전환한다. MainMenu의 `_text_action`은 `design_view.action`의 빈 스타일 Button에 원본 Label 문구를 연결하고 공유 accent/secondary 색으로 호버·포커스·누름을 구분한다. 설정의 선택은 keyboard focus와 별도로 유지하며 클릭 영역은 고정한다 |
| 플레이 HUD 정렬·배율 | Play _position_coin_slot, _layout_quests, _fit_navigation_action, play_design.tscn, quests/quest_hud.gd의 _fit_row | 오른쪽 끝이 고정된 224~304×44 한 줄 목표와 지갑은 QuestRow, 가방·시설·지도 60×60과 일시정지 48×48은 PlayHudButton을 쓴다. 아이콘과 입력 영역은 같은 비율로 확대한다. quest_screen_test.gd에서 배율과 수령 동작을 검사한다. |
| 장소 선택 | Play _open_map, _close_map, _change_stage 및 src/features/play/travel_map.gd | 지도는 stage_catalog.item_at과 game_session.stage_count로 5열 3단 진열과 장소별 수집 수를 그린다. stage_rules.unlocked로 잠금을 표시하고 game_session.change_stage가 이동 가능 여부를 판정한다. 지도 좌표는 assets/stages/travel_map.png에 대응한다. 입력 차단·잠금·비인접 이동·저장 복원은 campaign_test.gd에서 검증한다. |
| 시설 구매·강화 | `facilities_screen._purchase`, `_show_page`, `go_back`; `facility_world` | 미보유는 빈캔 10/15개 한 번 결제로 설치, 보유는 ‘업그레이드’ 텍스트 버튼으로 강화창 진입. 강화 비용은 Gold이며 이전 unlocked 저장은 추가 차감 없이 owned로 정규화한다. `_refresh_upgrade`가 현재/다음 값·단계·다음 비용·부족/최대·수집량 조건과 왼쪽 성능을 갱신한다. 강화에서 구매창으로 복귀하며 별도 관리·보상 카드는 없다. 설치 본체는 입력을 연결하지 않는다. 골드는 짧은 연출 뒤 자동 수령, 빈캔은 별도 클릭 수령한다 |
| 시설 골드 자동 수령 | `facility_world._start_gold_effect`, `_finish_gold_effect`; `game_session.collect_facility_gold(amount)` → `facility_rules.collect_gold` | 생산 금액은 기존 pending gold에 저장한다. 각 연출은 자신의 금액만 수령하며 기본 인자 생략은 진입 복구의 전체 수령이다. 표현 대기열은 저장하지 않고 중간 종료 후 다음 Play 진입에서 미수령액을 한 번 복구한다. 기존 골드 아이콘과 Preferences 모션 감소를 재사용한다 |
| 외부 의존성 연결 | app의 세션 주입·save_requested 연결; tests/support/game_fixture | UI는 파일 저장소를 직접 생성/호출하지 않음 |
| 테스트 대역 | tests/features의 Session 하위 클래스 | 랜덤 결과만 통제하고 실제 진행 계산을 mock하지 않음 |

자동 자판기 외형의 공유 소유자는 `assets/penpot/5009c98b-0fb2-816e-8008-d6373b0d4679.png`다. 1스테이지의 화이트·시안 2단×4열 원화이며 `facilities/world_design.tscn`, `purchase_design.tscn`, `auto_upgrade_design.tscn`이 같은 파일을 사용한다. 세 씬은 원화의 투명 여백을 포함한 균등 배율과 기존 보이는 높이·발밑 기준을 맞춘다. 교체 시 원화의 실제 알파 경계와 설치 접지 그림자를 함께 대조하며 UI별 그림 복사본을 만들지 않는다. 시설·손님 회귀와 실제 설치·구매·강화 렌더로 검증하고 Penpot 동기화 상태는 디자인 안내를 따른다.

## 검증 맵

| 영역 | 명령의 스크립트 경로 | 기대 관찰 |
| --- | --- | --- |
| 구매·저장·가격 | tests/features/gameplay_test.gd, purchase_price_test.gd | 연속 구매별 단일 차감·잔액 부족 무차감·획득 즉시 저장·가격·이전 구매 횟수 |
| 메뉴·백업·저장 오류 | tests/features/menu_test.gd | 글자 메뉴 실제 클릭·고정 순서·탭 순회·초기/설정 복귀 포커스·고정 클릭 영역·이어하기 툴팁 없음, 새 게임 백업·로드·ESC·수동 저장·실패 시 종료 차단·10억 초과 기존 pending 골드의 진입 복구와 즉시 저장 |
| 첫 골목 완료 | tests/features/first_alley_test.gd | 실제 구매의 배출·정보창 뒤에 완료 표시, 종료·복귀 시 확인 보존, 확인 후 반복 표시 방지 |
| 현지화 | tests/features/localization_test.gd | 5개 언어에서 메뉴·실제 음료 상세·해금 비용과 지원 글리프를 검증 |
| 통계 | tests/features/statistics_test.gd | 일시정지 중 요약·상품·재화/활동 및 수령·지출, 이전 저장 안내와 ESC 복귀 |
| 순차 퀘스트 HUD | tests/features/quest_screen_test.gd | 중앙 카드 제거·현재 목표 하나만 노출·뒤 목표 조기 수령 차단·실제 받기 클릭 후 다음 목표 전환·모두 수령 후 숨김·중복/로드 재지급 방지·이전 독립 수령 저장 호환·시설 1회 집계·소비 후 진행 유지·배경 수색/구매/피버 지속·ESC 일시정지·4개 해상도의 배율·골드 낙하/흡입/정리·연출 중 수색 |
| 음료·해금·표시 | tests/features/drink_screen_test.gd, drink_unlock_screen_test.gd, vending_display_test.gd | 클릭 선택·선택 음료의 상세 그림 전환·무반응 hover·독립 해금·콜라10/에너지15 비용·정확한 차감·강화 완료 후 해금 진열 유지·resize |
| 수색·연출·피버 | tests/features/search_test.gd, coin_effect_test.gd, search_fever_test.gd, punch_fever_test.gd | 정확한 지급·꽝·이펙트·pause·개수별 누적·순차 전환·펀치 종료 1초 구매 지연 |
| 배출·구매 영역 | tests/features/drink_dispense_test.gd, purchase_area_test.gd | 가격창·투입부만 결제, 빈 선반·병·배출구 무차감·구매 중 수색/능력·겹친 동전/음료·ID별 그림·묶음 완료 후 수색→펀치 합산/역순·중복 완료·큰 delta·저장 재진입·획득 알림 없음·반복 부족 알림 순서·pause·저장 재지급 방지 |
| 음료 상한·확률·추첨 | tests/features/expanded_skills_test.gd | cap 경계·초과 기록 저장/로드·정수 확률 합계/구간·황금 빈캔 해금/보장·피버 중복/반복·빈 후보 차감 방지 |
| 시설·설정 상태 | tests/features/facilities_test.gd, settings_test.gd | 빈캔 단일 구매→골드 강화의 재화·현재/다음 값·단계·비용 즉시 갱신, 부족/최대/수집량 조건→구매창 복귀·본체 무동작·빈캔 별도 클릭과 모달 차단·골드 자동 수령·중첩 연출별 부분 지급·중간 종료 후 반복 로드 중복 방지, 음소거·선택 상태·슬라이더 범위 |
| 저장 데이터 호환 | tests/integrations/progress_store_test.gd | 정수 키 획득량·독립 플래그·누락 필드·잘못된 타입/범위 정규화 |

수색 피버 링과 펀치 타격은 `assets/penpot/search_fever_ring.svg`, `punch_fever_impact.svg`의 원본 벡터를 사용한다. 동전 투입은 공통 coin_gold.svg, 피버 발광은 원본 PNG를 사용하며 UI 연출에서 보상 규칙을 재구현하지 않는다.

손님 애니메이션은 `customer_animation.gd`의 `show_clip`과 전용 SpriteFrames 리소스가 표현을 소유하고, `customer_flow.gd`가 시설 시계로 구매 손님의 걷기·방향 전환·조작·줍기·퇴장 상태를 정한다. 같은 소유자의 `_advance_passers`는 자동 자판기 설치 후 별도 등장 시계로 비구매 행인의 빈손 보행·통과·정리를 표현한다. 구매 손님과 행인은 공통 보행 속도로 좌우를 번갈아 진입하고 이동 방향을 바라보며 반대편으로 퇴장한다. 구매 손님은 경로 길이로 도착 예고 시간을 계산하며, 보행이 생산 주기보다 길면 다음 생산의 손님도 미리 출발시킨다. 생산 시점과 보상 규칙은 시설 소유자를 그대로 따른다. 행인은 생산 이벤트의 `pending` 손님과 분리하고 세션·보상·저장을 변경하지 않는다. 4종 외형 01·02·03·08의 상태별 아틀라스를 순환한다. 호흡 변형은 원본에서 미리 내보내며 게임에는 관절 좌표·런타임 변형 데이터를 두지 않는다. 게임은 발밑 기준을 유지하는 224×248 프레임과 수평 투명 여백 16px를 사용한다. 관련 검사는 `tests/features/customer_animation_test.gd`이며 설치 조건·구매/비구매 분리·빈손 통과·양방향 보행·5초 생산 주기의 연속 도착·이동 중 순간이동 방지·반복 등장·일시정지·퇴장 정리·재화 비변경을 보호한다.

전체 명령과 한계는 [품질·검증](05-quality-rules.md)을 따른다. 각 파일은 실제 저장을 쓰지 않으며 테스트 캡처는 `.godot/test_artifacts/`에 생성한다.

## 제외·주의 경로

- `.git/`, `.godot/`, `android/`: Git 내부·캐시·생성 출력. 캐시/미리보기를 구현 원본으로 삼지 않는다.
- `design/`, `docs/`, `tools/`: `.gdignore`로 Godot import 제외. 관련 UI 작업의 원본 안내는 선별해서 읽는다.
- `.uid`, `.import`: 리소스 식별·가져오기 메타데이터. 이동할 때 관련 파일과 함께 확인한다.
- 과거 design/v*·검토 시안·캡처는 현재 채택의 근거가 아니다. Penpot 링크와 DESIGN.md를 확인한다.
- `node_2d.tscn`은 현재 실행 경로 밖이며 새 진입점의 정규 예시가 아니다.
- `tools/build_scenes.py`는 이전 시안 미리보기다. 현재 앱의 빌드/설치/검증 단계로 실행하지 않는다.

`progress_store._load_campaign`은 이전 저장의 이동 가능 범위를 `legacy_reached`로 보존한다. 현지 구매·도장은 장소별로 복원하고 황금 획득과 확인 기록을 분리한다. `progress_store_test.gd`에서 재로드와 기존 엔딩을, `campaign_test.gd`에서 실제 화면의 연속 결제·해금·획득 확인·왕복을 검증한다. `campaign_playthrough_test.gd`의 시간은 고정 시드의 수색 시뮬레이션으로, 사람의 완주 시간과 구분한다.

`facility_world.refresh`는 `world_design.tscn`의 Machine·Bin에 각각 본체와 접지 그림자를 묶어 장소별 기준점에 놓는다. 주차장에서는 표지 오른쪽에 손님 정지점과 자판기를 함께 옮기고 Drops의 위치를 따로 맞춰 빈캔이 쓰레기통에 닿지 않게 한다. `advance`는 시설 규칙이 반환한 실제 수집량이 양수일 때만 투입구를 밝힌다. `play.gd`에서 모든 장소의 본체와 결제부를 시설·행인 다음에 그린다. `customer_flow.set_local_stage`는 현지 보도 높이를 맞춘다. `facilities_test.gd`는 주차장 왕복 접지·표지와 빈캔 간격·가장자리 수령·수집 표시를, `campaign_test.gd`는 두 시설을 설치한 채 여덟 장소 이동을 검증한다.

## 남은 경계

PC 실행 파일은 export_presets.cfg에서 만들고, assets/i18n의 PO가 5개 언어의 실제 표시를 담당한다. Steam Cloud·모바일 인증·CI는 후속 작업이다. 관련 제품 기획은 Notion을 직접 확인하고, 현재 코드에서 미정 밸런스를 확정 기획으로 승격하지 않는다.

## Linked Sources

| Source | Owns | Not covered | Evidence paths |
| --- | --- | --- | --- |
| [아키텍처](06-architecture.md) | 폴더·의존성·상태 소유권 | 제품 기획 | src/ |
| [검증 안내](05-quality-rules.md) | 명령·실행 결과·한계 | 새 기능 승인 | tests/ |
| [자료 안내](../design/README.md) | Penpot 연결·채택 원본 위치 | 런타임 코드 원본 | DESIGN.md, design/README.md |

시설 빈캔 연출은 기존 facility_world._animate_can_drop이 소유하며 customer_flow.reward_origin의 바닥 높이에 맞춰 낙하·튐·수평 굴림·회전을 표현한다. _set_can_drop_pose는 정착할 때 그림·입력 영역을 2배로 확대하고 실제 아트 경계로 접지를 맞춘다. Button은 입력·포커스를 유지하고 draw signal의 _draw_can이 공통 can_icon.svg·AccentLabel 색으로 호버·누름 반응과 간헐적 반짝임을 그린다. 착지 후 부유와 호버는 고정 입력 영역 안에서 그림만 움직인다. advance의 기존 표현 시계를 사용하므로 일시정지에 멈추고 모션 감소는 같은 2배 착지 상태와 밝기만 표시한다. 골드는 _start_gold_effect가 각 생산분을 추적하고, 실제 자동 수령이 성공하면 자동 자판기 옆에 해당 금액·동전과 효과음을 표시한다. 직접 빈캔 수령 성공 시 실제 수량과 수령음이, 모션 기본 설정에서는 파편도 나타난다. 생산분별 Tween은 _gold_effects에 연결한 금액만 한 번 수령한다. 종료 시 남은 미수령분은 기존 저장에서 복구한다. facilities_test는 확대된 가장자리의 실제 클릭 수령·접지·모달 차단·회전·모션 감소·일시정지와 입금 시점의 금액 표시·중첩 지급·저장 복구를 함께 검증한다. 앱을 생성하는 마지막 회귀는 기존 menu_test처럼 BGM 믹서 해제 대기 후 종료한다.

재화 아트는 `src/shared/ui/icons/coin_{bronze,silver,gold,emerald}.svg`와 `can_icon.svg`가 공유한다. Penpot Currency 원본을 내보낸 벡터이며 `gold_icon.tscn`·HUD·비용·해금·퀘스트·search_coin·coin_insert_fx에서 재사용한다. 빈캔 드롭과 보유량의 hover 정보는 제거했고 골드 정확한 금액 tooltip은 Play가 유지한다.
