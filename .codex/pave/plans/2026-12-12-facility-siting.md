# 설치 시설 배치와 수집 표시

시설 리뷰 수정. 남은 디자인 결정 0건. 코드·테스트 편집 전 사용자 통합 승인 완료.

- F1 active · user-confirmed · 주차장 접지와 지역 배경 간섭, 보조 자판기 시각 위계, 수집 성공 표시를 바로잡는다.
- F2 active · repo-evidenced · docs/04-design-rules.md, DESIGN.md 84·124, Penpot cd444aaf-0d8c-801b-8008-cda246e18650의 공통 시설·보상, src/features/facilities/world_design.tscn 31~66·110~146, src/shared/ui/themes/play_theme.tres 기준. 연결 원화와 기존 색·명암, 1152×648 배율, 2단 4열을 유지한다.
- F3 active · agent-assumed · 주차장 약 35px 하향 및 장소별 수평 간격은 렌더링 후 조정한다. 새 문구·상시 효과·입력·저장·확률·비용·보상 변경, 신규 시설·외부 배포는 범위 밖이다. 추가 확장 경계 없음.
- [x] owner-found · src/features/play/play.gd의 _change_stage → src/features/facilities/facility_world.gd refresh 및 world_design.tscn. 시설과 그림자를 함께 이동하고 필요시 effects/customer_flow.gd의 손님 위치와 보상 기준을 맞춘다. tests/features/facilities_test.gd에서 주차장 왕복 시 부유 재현·해소 및 가판대 바닥과 캔 가장자리 수령 확인.
- [x] owner-found · src/game/automation/facility_rules.gd의 collected → facility_world.gd advance. 성공할 때만 휴지통 투입구에 짧은 표시, 모션 감소 시 수집 표시와 일시정지 시 연출 보류 확인. 기존 시설 회귀에 성공과 미발생 구분을 포함한다.
- [x] owner-found · 설치·구매·강화 공통 자판기와 시설 위치, 필요시 assets/parking/background.png 및 assets/stages/places.png의 배경 간섭 해소. 8장소와 캔·손님·구매 상태를 Godot에서 검수한다. Penpot 01·02의 시설 원본·설치·보상 보드와 DESIGN.md, design/README.md, docs/07-codebase-guide.md에 관련 사항만 동기화한다.
- [x] Godot 4.7 --headless --editor --path . --import 및 --quit, docs/05-quality-rules.md의 --headless --path . --script 검사(시설·손님·주차장·캠페인·저장 포함), git diff --check 통과.

## 검증 결과

기존에는 첫 골목과 주차장이 같은 높이를 써서 주차장에서 두 시설이 떠 있었다. 회귀 검사가 주차장 노면, 수집 표시 부재, 오른쪽 캔 클릭 영역 겹침을 각각 재현했다. 그림자와 설치물을 묶고 손님 진입 및 캔 좌표를 맞췄다. 배경 PNG는 보존했고 설치할 때만 밝기를 조정했다.

- Godot 4.7 임포트·파싱, 27종 회귀, 1280×720 및 1920×1080 캠페인, 시설 연출 녹화, 공백 검사 통과. tests/features/campaign_test.gd에서 두 시설을 설치하고 8곳을 왕복했다.
- Penpot 01의 21개 설치·수집 보드 위치, 02 원본과의 인스턴스 연결, 주차장 내보내기 확인. 구매·강화 공통 PNG와 보상·저장 규칙 유지.
- macOS 서명·실행과 창 닫기 확인. 엔진의 --quit-after 강제 종료에서는 배경음 참조가 남았고 창 닫기에서는 재현되지 않았다. Windows ZIP 무결성 확인, Windows 실행 미검증.
