# 디자인 원본

디자인 SSOT는 [Penpot](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650), 기획 SSOT는 [Notion](https://app.notion.com/p/3fcb6b9ead24800aa7bce8a1e1b045de)이다. 편집·검수는 [DESIGN.md](../DESIGN.md), 마진·폰트·팔레트의 수치 요약은 [공통 UI 규격](../DESIGN.md#공통-ui-규격)을 따른다.

공통 UI 기준은 00의 [여백·정렬](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=490e660f-738c-80e7-8008-d0f0d410a6b5&board-id=46b2c0b1-c644-804e-8008-e9ce19a48f55), [글꼴·크기·행간](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=490e660f-738c-80e7-8008-d0f0d410a6b5&board-id=46b2c0b1-c644-804e-8008-e9ce4e7557d8), [색상 팔레트·역할](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=490e660f-738c-80e7-8008-d0f0d410a6b5&board-id=438228d3-7709-80fa-8008-d11fbc46be89)에 둔다. Atlassian·Carbon·Material·W3C 원문 링크와 프로젝트 적용 수치, 정렬 도식·역할별 글자 견본·색상 대비를 함께 확인한다. 간격은 공유 규격, 글자는 연결된 타입 스타일, 색상은 기존 공유 팔레트를 사용한다. 통계 세 탭·필터·빈 기록·안내창의 여백과 내부 픽셀 프레임도 이 기준으로 맞췄으며 게임 적용은 별도다.

시작 화면은 2026-11-08 채택한 [글자 메뉴](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=cebe859c-7117-8010-8008-e9a22bd83b6c)를 따른다. 제목과 메뉴는 공유 글자 스타일의 네이티브 Text이며 메뉴 배경·테두리·설명·저장 요약·장식 문구는 표시하지 않는다. 이어하기·새 게임은 각각 한 줄, 설정·종료는 같은 아랫줄에 둔다. 기존 [저장 없음](https://design.penpot.app/#/view?file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&frame-id=51ff814c-57a3-802e-8008-d25b0cb9e685), [이어하기 가능](https://design.penpot.app/#/view?file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&frame-id=51ff814c-57a3-802e-8008-d25b0de45e40), [백업 실패](https://design.penpot.app/#/view?file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&frame-id=51ff814c-57a3-802e-8008-d25b0f1115f4) 원본에 고정 배치와 포커스·비활성·재시도를 반영했다. 게임은 기존 `src/features/main_menu/main_menu.gd`와 `main_menu_design.tscn`에 적용하며 연결·검증은 [코드 안내](../docs/07-codebase-guide.md)를 따른다. 메뉴는 내보내기와 새 보기에서 확인했다. 자판기 공통 본체의 이전 원화 표시 문제는 아래 원화 표시 대기 항목을 계속 따른다.

1스테이지 자동 자판기는 화이트·시안 디자인의 2단×4열을 채택한다. 편집 원본은 02의 [자동 자판기 메인](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=a4035161-685a-8060-8008-d637682be43a)이며 Penpot의 설치·구매·강화 사용처와 게임은 같은 채택 PNG를 사용한다. [04 · 시안 비교](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=cebe859c-7117-8010-8008-e9a2930b4d75&board-id=c8bc558b-a83e-8050-8008-e9a392a99d97)의 나머지 네 디자인은 검토용이다. [레퍼런스·생성 자료](auto-vending-concepts/README.md)를 함께 확인한다.

화면에는 조작·비용·효과·오류 복구에 필요한 안내만 남긴다. 캔버스의 퀘스트·시설 메모는 편집·시연 주의사항으로 제한하고, 상세 기획과 작업 이력을 중복 기재하지 않는다.

[현재 게임 화면](https://design.penpot.app/#/view?file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&section=interactions&frame-id=55aeaacb-aa46-80be-8008-cdca500ac9c3)과 필수 상태는 01에 기능별로 모은다. 구매·수색의 채택 모션은 아래 03 원본, 손님 동작은 02 원본을 사용한다. 교체된 전체 장면 연속 프레임과 위치 검토 시안은 남기지 않으며, 후속 사용 예정인 통계·에셋은 유지한다.

02는 현재 사용하는 그림·UI 상태별 메인과 후속 통계 원본을 관리한다. [현재 연결 손님 파츠·조립 원본](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=46a0cf04-8550-8023-8008-d8f3ba983b7e)은 실제 화면이 참조하는 파츠·동작만 유지하고, 게임 손님 그림은 아래 승인된 4종 원본을 따른다. 교체된 손님 변형·구형 구매/수색 견본·중복 HUD와 비용 버튼은 현재 원본으로 사용하지 않는다. 구매·수색 모션은 03, 후속 상품·자판기·재료는 05를 따른다.

HUD 정렬은 기본 게임 영역의 보이는 가장자리·버튼 사이 간격 16px, 정사각 조작 프레임 외곽 44.8px, 아이콘 높이 24px를 적용한다. [공통 HUD 원본](hud-buttons/README.md)과 퀘스트 상시 진행 HUD를 사용하며 화면 크기에 맞춰 내부 그림·상태 프레임·입력 영역을 함께 확대한다.

일반 자판기의 표면·진열실 빛은 02의 [상품 제외 본체](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=bc6ae191-dc09-8041-8008-cf0ba90d335e), 접지는 [공통 선반 그림자](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=57cf90e6-1346-80ff-8008-d2e6269a39c0)에서 편집한다. 조작부 덮개는 같은 원화의 빨간 면을 마스크로 자르며, 조립 원본과 화면 인스턴스의 음료·슬롯 위치는 유지한다. 게임 적용 PNG와 아틀라스 구역은 [공유 소유자 안내](../docs/07-codebase-guide.md#공유-소유자정규-예시)를 따른다.

퀘스트는 02의 [상시 진행 HUD](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=790bd3fd-c08b-804e-8008-dc86331ca4af&layout=layers)와 [공통 행](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=280ac456-7a93-8056-8008-df7b5ff31a45&layout=layers)에서 편집한다. 크기를 바꿀 때는 컨테이너·그림·글자·받기 입력 영역을 함께 조정한다.

재화는 02의 [골드](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=57cf90e6-1346-80ff-8008-d2e7c0912fc5)·[빈캔](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=57cf90e6-1346-80ff-8008-d2e7c092588e) 공통 원본을 사용한다. HUD·비용·퀘스트·보상·투입에서 같은 그림과 비율을 재사용하고 금액별 코인은 색상만 바꾼다. 게임용 내보내기는 `src/shared/ui/icons/coin_*.svg`, `can_icon.svg`이며 연결 소유자는 [코드 안내](../docs/07-codebase-guide.md)에서 확인한다.

수색 안내·호버 표시는 [기본 플레이](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=55aeaacb-aa46-80be-8008-cdca500ac9c3)의 연결 인스턴스와 02의 공통 원본을 사용한다. 클릭 영역은 투명 여백을 제외한 자판기 높이의 하단 2%부터 기존 바닥 영역까지 포함한다.

[시설 구매 동선](https://design.penpot.app/#/view?file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&section=interactions&frame-id=794452ab-8261-80e1-8008-dbc02d6bcd4a&zoom=fit)은 메인 하단의 시설 아이콘에서 시작한다. 현재 편집 원본은 [시설 구매창](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&layout=layers&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=ab3ae66f-886e-80f5-8008-dbae482dc81b), [자동 자판기 강화](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&layout=layers&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=ab3ae66f-886e-80f5-8008-dbae482dc87c), [쓰레기통 강화](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&layout=layers&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=ab3ae66f-886e-80f5-8008-dbae482e09e1)이며 02 에셋 페이지의 공통 컴포넌트를 수정한다. 01 게임 화면의 ‘채택 / 시설 v2’ 보드들은 이 원본에 연결된 인스턴스다.

시설은 빈캔 10/15개로 한 번에 구매·설치한다. 미보유 행은 비활성 외형, 구매 버튼은 빈캔 아이콘·수량, 보유 버튼은 ‘업그레이드’로 구분한다. 강화 상세에는 현재 성능·다음 성능·단계·골드 비용을 표시하고 부족·최대 상태를 같은 원본에서 관리한다. 수집량이 현재 드롭 개수 이상일 때는 수집량 증가에 효과가 없다는 조건을 표시한다. 구매·각 시설 보유·모두 보유·강화·강화 직후·재화 부족·최대 상태는 01의 같은 시설 v2 구역에서 확인한다. 이전 시설 관리·보상 카드 보드는 삭제했으며 설치 본체 클릭에는 동작을 연결하지 않는다. 골드는 튀어오른 뒤 금액과 함께 선명하게 대기하고 페이드 후 자동 수령하며 빈캔은 별도 직접 수령한다. 시설·음료 창은 생산물과 행인보다 앞에 표시한다.

시설 골드의 편집 가능한 키프레임은 01의 [생산·수령 대기](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=280ac456-7a93-8056-8008-de3a77615c1d), [튀어오름 정점](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=280ac456-7a93-8056-8008-de3a7c1f7573), [선명한 대기](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=cebe859c-7117-8010-8008-e9a313710a0d), [자동 수령 완료](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=280ac456-7a93-8056-8008-de3a7facd881)에 둔다. 기존 연결 골드 아이콘을 사용하고 완료 시 아이콘을 숨긴다. [보기 모드](https://design.penpot.app/?screen=viewer&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&section=interactions&frame-id=280ac456-7a93-8056-8008-de3a77615c1d)는 상승·하강·1.2초 선명한 대기·0.3초 페이드 후 수령을 자동 연결한다. 키프레임 사이의 부드러운 이동·페이드는 실제 게임에서 검수한다.

쓰레기통 아트는 02의 [공통 원본](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=eb1d83d1-2566-809d-8008-d4480ac50cd6), 설치 후 배치는 위 시설 보상 상태에서 확인한다.

설치 전용 명암과 그림자는 01의 [주차장](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=88ea9932-3cdd-80e0-8009-15a578b42c79)부터 [강변 휴게소](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=88ea9932-3cdd-80e0-8009-15a5c49fa8d7) 등 장소별 배경·진열 구도에서 편집한다. [쓰레기통 자동 수집](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=6791ee97-44a2-80ee-8009-15d5f8425b67)은 첫 골목의 성공 상태다. 02의 두 공통 원본 연결과 구매·강화 밝기를 유지한다. 게임의 설치 레이어는 `src/features/facilities/world_design.tscn`, 위치와 수집 표시는 같은 폴더의 `facility_world.gd`에 있다.

| 원본 | 용도 |
| --- | --- |
| [00 · 디자인 시스템](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=490e660f-738c-80e7-8008-d0f0d410a6b5&layout=layers) | 공유 색상·폰트와 인스턴스 견본 |
| [01 · 게임 화면](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers) | 채택 화면·상태·배치 |
| [02 · 에셋](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers) | 에셋·컴포넌트 원본 · [음료 원본](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=6d00bd1a-d292-8094-8008-d0f9484645ce) · [자판기 조립 원본](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=bc6ae191-dc09-8041-8008-cf0ab4c1d40c) · [자동 자판기 원본](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=a4035161-685a-8060-8008-d637682be43a) |
| [03 · 현재 모션](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=fd623fec-3fc4-8008-8008-e6ff661fcc7b&layout=layers) | 채택한 구매·펀치·수색 동전·빈캔 낙하 원본 |
| [04 · 자동 자판기 시안](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=cebe859c-7117-8010-8008-e9a2930b4d75&layout=layers) | 후속 검토 중인 외형 시안 |
| [05 · 향후 에셋·공통 원본](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=6587dfe1-cdcc-8063-8008-cfe00be50226&layout=layers) | 후속 상품·자판기·해금 재료와 공유 UI 원본 |

음료 상세는 아래 채택 음료 시안에서 편집한다. 효과 문구는 의미 단위로 줄을 나누고 아래 상태 안내와 분리한다. 선행 음료 안내 없이 빈캔 비용으로 해금하고, 긴 본문과 획득·강화 상태도 같은 효과·상태 영역을 사용한다.

2026-11-27 음료 상세 상태 미동기화. 황금 미당첨으로 다시 나오는 최대 강화 물은 획득·강화 수만 표시한다. 게임에는 적용했고, Penpot 편집기 연결이 없어 채택 시안의 해당 상태 반영은 대기 중이다.

[손님 4종 승인 동작 원본](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=f128a085-12ce-8061-8008-da762abc6bce)은 기본 01과 추가 02·03·08의 연결된 상체·하체 파츠, 보행·정지·조작·줍기·수령·퇴장 견본을 담는다. 팔꿈치·무릎 분할 회전 없이 그림을 교체하며, 호흡은 공유 정점 메시로 상체를 변형하고 발을 고정한다. 기본 6보행은 기존 승인 원본을 유지한다.

## 퀘스트 UI

[순차 진행·보상 수령 시연](https://design.penpot.app/#/view?file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&section=interactions&frame-id=790bd3fd-c08b-804e-8008-dc86c6a2af83&zoom=fit)에서 동전 진행 → 동전 받기 → 빈캔 진행 → 빈캔 받기 → HUD 숨김을 확인한다. [동전 보상 가능 화면](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=790bd3fd-c08b-804e-8008-dc86ccd331b6&layout=layers)은 같은 공통 HUD의 연결 인스턴스다. 진행 화면의 자동 전환은 시연용이며 실제 게임은 누적 진행과 수동 수령을 따른다.

우측 상단의 304×44 한 줄에 현재 퀘스트 한 개만 표시한다. 공통 코인·빈캔 아이콘, 짧은 목표명, 현재/목표를 묶고 달성 후 ‘받기’를 표시한다. 동전 → 빈캔 순서로 수령 후 다음 미수령 목표로 교체하며 모두 수령하면 HUD를 숨긴다. 메모지 열기 버튼·목록창·배경 음영·퀘스트 모달은 사용하지 않는다. 기존 크림 패널·픽셀 버튼·공유 글자 스타일을 재사용하며 글자는 네이티브 Text로 유지한다. 게임 적용은 `src/features/quests/hud_design.tscn`·`hud_row_design.tscn`과 `quest_hud.gd`를 따른다. 목표·보상 수치는 기존 구현의 임시 견본이다.

중앙 상단 퀘스트 달성 카드는 제거한다. 이전 카드 원본·사용 인스턴스는 삭제하고 관련 시연은 [중앙 알림 없는 보상 가능 화면](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=790bd3fd-c08b-804e-8008-dc86ccd331b6&layout=layers)으로 변경한다. 기존 골드 폭발 → 바닥 낙하·대기 → 골드 HUD 흡입은 유지하며 상시 HUD와 연출은 배경 수색·구매·피버를 차단하지 않는다.

시설 골드는 자동 자판기 옆에서 동전으로 표시하고 자동 입금 시점에 금액과 소리를 연결한다. 빈캔은 발밑 높이의 바닥에 떨어져 한 번 튄 뒤 옆으로 굴러 눕는다. 첫 착지와 직접 수령은 각각의 금속음으로 구분하고 수령 지점에 실제 수량과 작은 파편을 표시한다. 바닥 빈캔은 그림·클릭 영역을 2배로 확대하고 호버·누름 반응과 간헐적인 픽셀 반짝임을 표시한다. 착지 후 그림만 잔잔하게 부유하며 클릭 영역은 고정한다. 모션 감소 시 같은 2배 착지 상태와 밝기 반응을 유지하고 부유·반복 반짝임·호버 크기 변화는 끈다. [부유·상호작용 원본](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=cebe859c-7117-8010-8008-e9a41a108d65)은 기존 Currency 연결 인스턴스로 작성하며 상승·정점·하강·호버·누름·모션 감소·수령 완료를 포함한다. 원본의 단계별 재생과 게임의 연속 보간을 구분한다. 일시정지·모달 입력 차단·15초 소멸·쓰레기통 자동 수집 규칙을 유지한다.

## 음료 선택·관리 UI 통일

2026-11-06 사용자가 시안 적용과 UI 통일 구현을 승인했다. [채택 음료 시안](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=0411243f-ff8c-8001-8008-e6ee0a6746a4)에서 선택과 자물쇠의 독립 표시, 400×430 상세 패널, 의미→확률 행→조건 배치를 편집한다. 이전 상세 상태 견본의 좁은 배치는 새 기준으로 사용하지 않는다. 게임은 `src/features/drinks/drink_screen.gd`와 `src/data/drink_catalog.gd`를 사용한다.

시설·설정·일시정지는 기존 청색 패널과 버튼을 유지하고 Noto 본문18/보조16 및 같은 역할의 정렬을 통일했다. 원본은 기존 01 설정·일시정지와 02의 시설 구매·자동/쓰레기통 강화 컴포넌트다. 게임은 기존 `src/features/{facilities,settings,pause}/*_design.tscn`과 공유 `src/shared/ui/themes/play_theme.tres`의 MenuPanel/MenuBody/MenuCaption을 사용한다. 새 테마나 런타임 에셋 복사본은 만들지 않았다.

Penpot의 이전 부분 시안이 존재함을 확인하여 새 화면을 중복 생성하지 않고 수정했다. 음료 상세 그림40×60·상태·선택, 설정/일시정지19개·시설46개 텍스트 스타일, 설정/일시정지24개·시설11개 정렬/외곽선 변경의 편집 응답을 받았다. Chrome 새로고침·MCP 재연결 후 채택 보드 이름·상세 그림 크기·상태 문구·음량18·시설 단계16/다음 값18과 좌표를 재조회해 저장을 확인했다. 음료 및 시설 원본을 내보내 검수했다. 다만 원본의 자판기 표면은 아래 11월5일 미동기화 항목을 계속 따른다. 이 작업의 UI 저장 확인을 자판기 원화 전체 동기화 완료로 확대하지 않는다.

## 현재 모션

[채택 모션 재생](https://design.penpot.app/#/view?file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=fd623fec-3fc4-8008-8008-e6ff661fcc7b&section=interactions&frame-id=fd623fec-3fc4-8008-8008-e70129738f41&zoom=fit) · [편집 가능한 원본](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=fd623fec-3fc4-8008-8008-e6ff661fcc7b&board-id=fd623fec-3fc4-8008-8008-e70129738f41).

03 · 현재 모션은 편집 가능한 키프레임을 재생한다. 11월 18일 승인한 변경의 반영 상태는 아래 미동기화 항목을 따른다. 변경 전 비교 기준과 미채택 대안은 삭제했다. 시작 안내에서 항목을 고르고 재생하며, 처음으로·멈춤과 모션 목록으로 돌아간다. 기존 음료·자판기·Currency 연결 인스턴스를 재사용한다.

- 구매 시 진열등이 당첨 음료에서 멈추고 본체 반동과 함께 병이 튀어나온다. 병이 배출구에 착지하면 섬광이 능력 버튼으로 날아간다.
- 펀치: 기존 반동을 유지한다. 시연은 같은 입력 방향의 100ms 간격 5회, 0.60초 구간을 4배 느리게 보여준다.
- 일반 수색은 손이 긁는 방향과 먼지를 맞춘다. 발견한 동전과 획득 금액은 자판기 아래에서 함께 솟는다.
- 빈캔: 짧게 튀고 옆으로 누워 두 번 흔들린 뒤 0.84초에 정착한다. 착지 이후의 부유·호버·누름·수령은 위 01 시설 보상 원본을 따른다.

시연은 편집 가능한 키프레임이며 게임 녹화나 엔진 재생을 대체하지 않는다. 키프레임 사이 보간·음향·전체 장면의 동시 효과는 실제 게임에서 검수한다. 손님 동작의 의도적인 끊김은 기존 승인 기준을 유지한다.

## 통계

[일시정지 → 통계 시연](https://design.penpot.app/?screen=viewer&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&section=interactions&frame-id=51ff814c-57a3-802e-8008-d25b27e800e0&zoom=fit)에서 요약 / 상품 / 재화·활동과 뒤로 복귀를 확인한다. 편집 화면은 01의 [요약](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=d2f1191f-3677-8068-8008-e9adc8c0656f), [상품](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=d2f1191f-3677-8068-8008-e9adf0088e93), [재화·활동](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&board-id=d0a387a9-fccb-808f-8008-e9beb4b409aa)에 둔다. [기록 없음](https://design.penpot.app/?screen=viewer&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&section=interactions&frame-id=d2f1191f-3677-8068-8008-e9adfe897be5&zoom=fit)도 세 탭의 0/— 상태를 연결한다.

02의 [공통 화면 원본](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=d5dba295-b31e-8063-8008-e9aba0a1fc94), 요약 내용·상품 내용·[재화·활동 내용](https://design.penpot.app/#/workspace?team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&board-id=d0a387a9-fccb-808f-8008-e9be2c277388)·메뉴 통계 버튼을 연결 컴포넌트로 편집한다. 청색 패널·Pixel A 프레임·Cafe24/Noto 공유 글자·상품/빈캔 그림을 재사용한다. 상품의 스테이지·분류 선택은 독립적으로 유지하고 자판기별 구매·지출을 함께 표시한다. 현재 콘텐츠인 음료 15종은 견본이며 게임 전체 상품 수가 아니다. 기록이 없는 상품 필터는 비활성으로 표시한다. 집계 기준과 축약 골드의 정확한 금액은 닫을 수 있는 안내창으로 연다.

누적 기록·현재 저장 기준·일시정지 메뉴 진입은 사용자 확정이며 상세 집계 규칙은 Notion과 [PRODUCT](../PRODUCT.md#통계)를 따른다. 화면 숫자는 검수용 예시다. 2026-11-08 원본 내보내기와 새 보기에서 메뉴 진입·세 탭·필터·안내창·뒤로 복귀를 검수했다. 보기 모드의 금액 클릭은 시연용이며 게임에서는 기존 정확 금액 툴팁 규칙을 유지한다. 게임에서는 일시정지 메뉴에서 통계를 열고 ESC·뒤로로 같은 메뉴에 돌아간다. 실제 데이터와 세 탭은 [통계 씬](../src/features/statistics/statistics_screen.tscn)이 표시한다.

## 캔버스 백팩

Penpot `02 · 에셋`에서 [닫힌 백팩](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=04dfccdf-6ebc-80b8-8009-08febab011bd)과 [열린 백팩](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=04dfccdf-6ebc-80b8-8009-08fed2fb718e)을 각각 메인 컴포넌트로 관리한다.

첫 골목의 [기본 플레이 보드](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=55aeaacb-aa46-80be-8008-cdca500ac9c3)에 닫힌 백팩을, [구매 수납 키프레임](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=fd623fec-3fc4-8008-8008-e6ff661fcc7b&layout=layers&board-id=fd623fec-3fc4-8008-8008-e700c61b638d)에 열린 백팩을 연결한다. 게임 원화는 [닫힘](../src/shared/ui/icons/backpack_closed.png)과 [열림](../src/shared/ui/icons/backpack_open.png) PNG다.

기본 플레이 보드의 하단 가방을 높이 약 72px로 키우고, 오른쪽에 [빨간 시설 자판기 원화](../src/shared/ui/icons/facilities_machine.png)를 같은 바닥선에 배치한다. 두 아이콘은 각각 음료 창과 시설 구매 보드로 연결한다.

## 스테이지 2 주차장 시안

[주차장 · 컵라면 가방 배치](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=6587dfe1-cdcc-8063-8008-cfe00be50226&layout=layers&board-id=345adf98-6b85-80be-8009-10e16c59aedf)는 `05 · 향후 에셋·공통 원본`의 배치 보드다. 가방은 편집 가능한 이미지 레이어이며 [기존 게임 원화](../src/shared/ui/icons/backpack_closed.png)를 사용한다. 게임에서는 첫 골목과 같은 위치·크기·버튼을 공유하고 주차장에서 컵라면 5열 3단 진열과 선택 상세를 연다.

[컵라면 9종 원화](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=834dfd1e-b0ee-80cb-8009-08f46837352b)는 `02 · 에셋`의 메인 컴포넌트다. 게임은 [런타임 에셋](../assets/parking/)에서 배경·빈 본체·상품 시트를 읽고, 진열 상품을 각 칸에 표시한다. 주차장 HUD와 컵라면 선택 상세는 [캠페인 조작 화면](#캠페인-조작-화면)에 있다.

[RAMEN 빈 본체](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=834dfd1e-b0ee-80cb-8009-08d5b4fb2d00)는 `02 · 에셋`의 메인 컴포넌트다. [투명 PNG](stage-two-parking/ramen_machine_empty.png)는 1086×1448이다. 내장 이미지 편집 도구에서 컵라면만 전부 제거하고 영어 간판, 빈 선반 3단, 선택 버튼 9개를 유지했다. Penpot 새로고침 후 저장을 확인했다.

자동차 단독 원본: `02 · 에셋`의 [스테이지 2 / 자동차 / 크림 경차 / 투명 PNG](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=834dfd1e-b0ee-80cb-8009-08d2c52b217e). [PNG](stage-two-parking/cream_car.png)는 1536×1024 투명 배경이며 잘린 차체를 복원했다. 2026-12-02 메인 컴포넌트 업로드와 새로고침 후 저장을 확인했다. 내장 이미지 편집 도구에 사용한 지시: “주차장 배경의 크림 경차만 분리하고 잘린 차체를 복원하며, 원래 방향·색·픽셀 화풍을 유지하고 배경·바닥·그림자를 제거해 투명 PNG로 출력.”

[주차장 배경 · 벤치·차량 배치 · 자판기 제외](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=6587dfe1-cdcc-8063-8008-cfe00be50226&layout=layers&board-id=834dfd1e-b0ee-80cb-8009-08d1c6d4ea1b)는 `05 · 향후 에셋·공통 원본`에 있다. 2026-12-02 PNG 원화(1671×941)를 별도 보드로 업로드하고 새로고침 후 이미지와 보드명이 유지되는 것을 확인했다. 왼쪽 벤치·주차선 안의 차량·중앙 빈 공간을 유지한다. 2026-12-12 이 보드와 게임에 기존 1671×941 원화를 복원했다.

주차장 라멘 자판기는 [A안 · 적갈색 개방형 본체](stage-two-parking/terracotta.png)를 채택했다. [주차장 시안 보드](stage-two-parking/concepts.html)에서 첫 진열 2종과 전체 진열 12종을 확인할 수 있다. B안은 비교용이다. 각 [라멘 PNG](stage-two-parking/menu)는 투명 배경이며 자판기 본체와 별도로 편집·배치할 수 있다. 보드의 배치 단위는 1152×648이며 퀘스트·골드 수치는 화면 검토용이다.

## 여덟 장소의 배경과 진열

2026-12-12 첫 골목과 주차장을 기준으로 후속 여섯 장소의 배경·본체를 맞췄다. 같은 배율에서 원화의 픽셀 질감과 물체별 명암을 먼저 대조한다. 게임 화면에서 수색 중인 손, 선택 상품과 투입구가 배경 소품과 구별되는지 점검한다. [시각적 우선순위](../DESIGN.md)를 따른다.

- [첫 골목 메인](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=d7a10464-8e4d-803c-8008-ceb327376c4d)의 이미지와 [게임 적용 파일](../assets/penpot/cd444aaf-0d8c-801b-8008-ce975c423d25.png)을 원본으로 복원했다. 시작·플레이·음료 화면이 공유하며 파일명과 Penpot 이미지 ID가 일치한다.
- [주차장 메인](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15a544ce7a72)과 05의 주차장 배경·가방 배치 보드는 [게임 배경](../assets/parking/background.png)을 쓴다. [주차장 구도](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15a578b42c79)는 RAMEN 빈 본체와 컵라면 9종을 분리했다.
- [역 앞 가판대부터](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15a51c2377ec) [축제장까지](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15a5d5a3fd3b) 02의 [배경](../assets/stages/places.png)·[본체](../assets/stages/machines.png)·[상품](../assets/stages/items.png)은 게임과 같은 구획으로 잘라 쓰는 컴포넌트다. 01의 ‘배경·진열 구도’ 보드에서는 각 인스턴스와 수색 손을 분리해 배치를 확인할 수 있다. 조작 상태와 진행 패널은 이 구도 보드에서 제외했다.

### 지역별 배경

2026-12-12 [배경 아틀라스](../assets/stages/places.png)의 2열 3행과 [자판기](../assets/stages/machines.png) 위치는 그대로 둔다. Penpot 02에서 각 배경 메인의 원화 레이어 이름에 모티브가 된 도시를 적었다. 01의 연결 인스턴스에서 같은 구도를 확인한다. 아래 도시는 실제 지리를 재현하지 않고 풍경에 참고한 곳이다.

| 장소 | 도시 | 화면에서 구별하는 단서 |
| --- | --- | --- |
| [역 앞 가판대](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15a586d5a072) | 영국 런던 | 비 갠 석판길, 역의 철골 지붕과 빨간 이층버스 |
| [동네 목욕탕](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15a58f2a33f7) | 한국 부산 | [원통형 목욕탕 굴뚝](https://v.daum.net/v/20250805175640300), 민트색 타일과 비탈길 |
| [야시장](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15a5bc307132) | 이탈리아 나폴리 | 줄무늬 차양 아래 피자 화덕과 철제 발코니 |
| [강변 휴게소](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15a5c49fa8d7) | 스위스 루체른 | [카펠교와 물의 탑](https://www.luzern.com/en/poi/chapel-bridge), 설산과 자전거 |
| [완구점](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15a5cd710907) | 독일 뉘른베르크 | 눈 쌓인 목조 상점과 호두까기 인형 |
| [축제장](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15a5d5a3fd3b) | 멕시코 과나후아토 | 종이 장식과 노란 종탑, 언덕에 모인 색색의 집 |

### 지역별 본체와 포장

- [자판기 6종](../assets/stages/machines.png)은 [런던 역 시계](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15a52e06002e)부터 부산의 민트색 타일, 나폴리의 줄무늬 차양, 루체른의 목조 지붕, 뉘른베르크의 호두까기 인형, 과나후아토의 해와 종이 장식 순이다. 본체 두 행의 선반과 투입창 높이를 각각 맞춘다.
- [공용 상품 원화](../assets/stages/items.png)는 [런던 잡지](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15a5354870f5) 2종, 나폴리 화덕 피자 4종, 완구점과 축제장의 피규어 9종을 담는다. 축제 기념품은 날개 달린 고양이로 자판기와 엔딩에서 같은 그림을 쓴다.
- [지역 포장](../assets/stages/local_goods.png)의 앞 두 줄은 [부산 음료 11종](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15b20d503949), 아래 한 줄은 [루체른 컵라면 2종과 피자 4종](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=78528b83-c102-8057-8008-cec032c8f181&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15b20e8a97b1)이다. 02에서 각각 메인 컴포넌트로 관리하고 01의 지역별 구도에서 연결해 쓴다. 첫 골목 음료와 주차장 컵라면은 원래 그림을 유지한다.
- [추가 컵라면 6종](../assets/parking/extra_cups.svg)과 [이후 지역 상품 58종](../assets/stages/extra_goods.svg)은 아래 전체 진열 보드의 개별 벡터와 대응한다. 도장 아이콘은 [stamp.svg](../src/shared/ui/icons/stamp.svg)다. 그림 순서와 진열 위치는 [컵라면](../src/data/ramen_catalog.gd)의 ORDER, [이후 지역](../src/data/stage_catalog.gd)의 SHELVES에서 연결한다.

## 캠페인 조작 화면

[공통 결제부 원본](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=6791ee97-44a2-80ee-8009-15e910703c51)은 01에서 LCD·강철판·투입구·표시등을 편집할 수 있다. [공통 결제와 수색](../src/features/play/play.gd), [가격창과 투입구](../src/features/play/effects/machine_controls_art.gd), [목표 한 줄](../src/features/quests/quest_hud.gd)을 8개 장소에서 공유한다. [주차장](../src/features/play/parking_view.gd)과 [이후 선반](../src/features/play/stage_view.gd)은 상품 배치와 진열 상태 표시을 담당한다.

Penpot 01에서 각 장소의 첫 진열과 전체 진열을 나란히 비교한다. 1152×648 화면에서 재화와 한 줄 목표, 결제부·수색·가방·시설·이동·일시정지 위치를 공유한다. 표시 금액은 구성 예시다. 선반은 읽기 전용이고 해금은 [공통 가방 · 야시장 버섯 해금](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=6791ee97-44a2-80ee-8009-15fdc39f6ae5)에서 확인한다.

| 장소 · 처음 2종 | 5열 3단 | 13번째 칸 |
| --- | --- | --- |
| [주차장](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15b7525a254e) | [주차장 15종](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=6791ee97-44a2-80ee-8009-15fce88228d3) | 골드 라면 |
| [역 앞 가판대](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15b756ae296d) | [역 앞 가판대 15종](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=6791ee97-44a2-80ee-8009-15fd07862540) | 황금 창간호 |
| [동네 목욕탕](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15b6afe084b4) | [동네 목욕탕 15종](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=6791ee97-44a2-80ee-8009-15fd254fc591) | 황금 유자차 |
| [야시장](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15b8b7dd263a) | [야시장 15종](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=6791ee97-44a2-80ee-8009-15fbc9f62d65) | 황금 화덕 피자 |
| [강변 휴게소](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15b8c00ddfa8) | [강변 휴게소 15종](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=6791ee97-44a2-80ee-8009-15fd426c01c8) | 황금 퐁뒤 피자 |
| [완구점](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15b8cdb1ccbe) | [완구점 15종](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=6791ee97-44a2-80ee-8009-15fd61c68b7a) | 황금 기관차 |
| [축제장](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15b8d67f7282) | [축제장 15종](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=6791ee97-44a2-80ee-8009-15fd8239afb7) | 축제 기념 피규어 |

[축제의 밤](https://design.penpot.app/?screen=workspace&team-id=ce180602-f36b-8035-8008-cda23f0a1b46&file-id=cd444aaf-0d8c-801b-8008-cda246e18650&page-id=55aeaacb-aa46-80be-8008-cdca4fa29ef0&layout=layers&board-id=88ea9932-3cdd-80e0-8009-15b96e844057)은 축제 기념 피규어를 처음 뽑아 확인하면 열린다. 기존 진열장과 가운데 놓기, 주차장 이전 가방 등은 ‘보관’ 보드에 남겨 두었다. 옛 보기 모드의 이동 연결은 현행 플레이 검증에서 제외한다.

## 미동기화·검수 대기

2026-12-13 주차장 이후 7개 지역의 첫 진열·전체 진열과 가방 대표 상태를 Penpot 01에 반영했다. 아래 세부 상태와 음료·통계·모션 원본의 추가 검수는 남아 있다.

- `src/features/play/parking_view.gd`의 투입부 누름, 매운맛 피버와 구매 후보 소진, 가방에서 해금한 뒤의 상태 전환.
- `src/features/play/play.gd`와 `effects/drink_dispense_fx.gd`의 컵 배출·가방 수납·골드 라면 강조·모션 감소, `src/features/drinks/drink_screen.gd`의 첫 획득 체크, `src/features/quests/quest_hud.gd`의 부족 도장 수령, `src/features/statistics/statistics_screen.gd`의 두 자판기 필터와 지출 구분이 대상이다.

2026-12-03 하단 아이콘 변경은 기본 플레이 보드에 반영했다. `03 · 현재 모션`의 기존 수납 키프레임은 새 아이콘 배치와 병 도착 좌표의 연속 검수가 남아 있다.

2026-11-27 연결된 편집기가 없고 지정 파일의 Chrome 편집 링크에서 로그인을 요구했다. 01 기본 플레이·순차 목표·완료 보드와 02 공통 자판기에 새 게임 목표·실습, 구매 가능 LCD와 투입구, 수색 포커스, 황금 음료 완료 카드를 반영하고 저장을 확인해야 한다. 01 기본 플레이의 목표명 ‘첫 음료’·‘음료 해금’, 하단 ‘음료’·‘시설’ 버튼과 02 자판기의 선반·결제부도 같은 원본에 반영해야 한다. 로컬에서 [하단 메뉴 원본](../src/features/play/play_design.tscn)과 [자판기 조립 원본](../src/features/play/vending_machine.tscn)을 편집할 수 있다. 편집 가능한 [결제판](../src/features/play/effects/coin_slot_plate.svg)과 [접지 그림자](../src/features/play/effects/cabinet_shadow.svg), [플레이 씬](../src/features/play/play.tscn), [목표 HUD](../src/features/quests/hud_design.tscn)를 같은 원본 갱신에 사용한다.

주차장의 초기 상품 비교 시안은 05의 원격 저장을 확인하지 못했다. 기존 컵라면 9종과 A안 본체는 [02의 채택 원본](#스테이지-2-주차장-시안)을 사용한다.

2026-11-18 승인한 일반 수색, 진열등·배출구 착지·능력 전달은 위 03 모션에, 퀘스트 금화·시설 자동 골드·빈캔 수령은 01 플레이·시설 보상 원본에 반영해야 한다. Penpot MCP에 편집 인스턴스가 연결되지 않았고 지정 파일을 브라우저로 열면 로그인이 필요했다. 게임과 Notion의 새 기준으로 원본 키프레임을 갱신한 후 저장·재생을 확인한다.

자동 자판기 검토 시안: 04의 새 네 시안 PNG 업로드는 확인했으나 비교·개별 확대 보드 교체는 미완료다. 해당 보드의 이전 그림을 새 시안 또는 채택 원화로 간주하지 않는다. 현재 채택 PNG와 새 검토 시안은 [자료 안내](auto-vending-concepts/README.md)에서 구분한다.

구형 에셋 잔여 항목: 원본 없는 QuestPanel 라이브러리 메타데이터가 남아 있다. 편집 API에 컴포넌트 삭제 기능이 없고 UI에서도 원본 없는 항목을 펼치지 못해 삭제를 확인하지 못했다. 실제 구형 보드·에셋 원본은 삭제했으며 이 메타데이터를 현재 디자인 원본으로 사용하지 않는다.

2026-11-08 시설 골드의 선명한 대기와 빈캔 부유 원본을 01에 반영했다. 기존 미동기화였던 빈캔의 2배 크기·반짝임·호버·누름·고정 클릭 영역·모션 감소·수령 상태도 같은 Currency 연결 인스턴스로 작성했다. 저장 후 편집 탭을 다시 불러왔고 새 보기 탭의 부유 단계 재생을 확인했다. 보기 탭의 클릭 수령 최종 확인은 브라우저 도구 응답 지연으로 미완료다. 실제 게임에서는 GPU 렌더와 클릭 수령을 검증했다. 03의 빈캔 원본은 낙하·굴림·0.84초 정착 구간이며 현재 착지 후 상태는 위 01 원본을 따른다. 다른 사용처의 시각 검수 범위는 아래 항목을 따른다.

일반 자판기의 현재 원화와 빨간 면 마스크는 02 공통 원본을 따른다. 01의 본체 연결 인스턴스는 외부 위치·균등 배율·음료 해금 상태를 유지하며 원본 비율로 정규화했다. 01 기본 플레이·확대 음료 화면의 저장 후 렌더링을 확인했다. 그 밖의 사용처·접지 그림자 전체 시각 대조는 별도 검수 범위다.

손님·행인의 보행 속도와 좌우 등장·반대편 퇴장은 게임에서 검수한다. 동작 그림은 위 02의 승인된 4종 원본을 사용하며, 삭제된 01의 이전 전체 장면 견본을 원본으로 복구하지 않는다.

연결 복구 후 순차 퀘스트 공통 원본·플레이/애니메이션의 한 줄 HUD와 중앙 카드·목표 상세 패널 제거를 저장했다. 새 보기 탭에서 동전 → 빈캔 → 모두 완료 후 HUD 숨김을 확인했으며 이전 독립 수령 시연은 대체했다.

지난 재화 통일 작업의 전체 사용처 시각 전수 대조는 별도 대기다. 대상은 연결 파일 `cd444aaf-0d8c-801b-8008-cda246e18650`의 01 게임 화면·02 재화 공통 원본이며, 이번 퀘스트 저장·동작 확인을 재화 전체 사용처의 시각 검수 완료로 확대하지 않는다.
