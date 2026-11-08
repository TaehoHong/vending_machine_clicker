# 1스테이지 자동 자판기 외형 적용

- 사용자 확정: 첨부한 화이트·시안 자판기를 2단×4열로 만들어 1스테이지에 적용한다.
- 기존 소유자: owner-found. 자동 자판기는 assets/penpot/5009c98b-0fb2-816e-8008-d6373b0d4679.png를 world_design·purchase_design·auto_upgrade_design에서 공유한다. 진행·손님·생산 소유자는 그대로 사용한다.
- 범위: 공유 원화 교체, 세 씬의 균등 배율·투명 여백·바닥선과 그림자 보정, Penpot 자동 자판기 메인 컴포넌트 및 사용처 동기화, 디자인/기획 요약·원문 반영. 다른 네 신규 시안은 검토용으로 보존한다.
- 승인: 사용자의 이거 2x4로 해서 적용 요청에 따른 적용 작업이다. 생산·가격·해금·보상 규칙 변경은 범위 밖이다.
- 새 테스트는 추가하지 않는다. 이미지의 구도·접지는 실제 GPU 렌더로 검수하고 기존 시설/손님 회귀를 사용한다.

## 체크리스트

- [x] 첨부한 채택 디자인으로 4열×2단 PNG를 생성하고 8개 음료·8개 버튼을 시각 확인한다.
- [x] 공유 PNG와 world_design.tscn·purchase_design.tscn·auto_upgrade_design.tscn의 그림 배치를 맞춘다. 기대: 균등 배율과 기존 발밑 높이 유지.
- [x] 로컬 안내·Notion에 1스테이지 채택본을 반영하고 검토 시안과 구분한다.
- [ ] Penpot 메인·연결 사용처·04 비교 보드 동기화. 새 탭·재연결·직접 편집을 시도했으나 suspended/비활성 페이지 오류·브라우저 시간 초과로 저장 확인 대기. 대상·사유는 design/README.md에 기록했다.
- [x] Godot 4.7 import·parse, facilities_test.gd·customer_animation_test.gd, 실제 설치·구매·강화 화면을 검수한다.
- [x] 실제 diff·공백 검사 후 로컬 main에 반영했다. 구현 514836a, 통합 bed101c. 최신 main의 통계·시작 메뉴 안내를 보존하며 문서 충돌을 해소했고 시설 원화·씬의 작업 브랜치와 main 일치를 확인했다. push·PR은 만들지 않았다.

## 검증 근거

- /Applications/Godot.app/Contents/MacOS/Godot: 4.7.stable.official.5b4e0cb0f.
- import 통과. facilities_test·customer_animation_test는 각각 /private/tmp/stage1-auto-facilities.log·stage1-auto-customers.log로 로그를 분리해 완료 문구와 exit 0을 확인했다. 기본 user:// 로그 저장이 sandbox에서 차단된 초기 실행은 실패로 구분한다.
- 실제 Metal 렌더의 .godot/test_artifacts/stage1-auto/{play,customer,purchase,upgrade}.png에서 8개 음료·균등 배율·기존 높이와 발밑·모달 표시를 확인했다. 진행·생산·손님 동작 코드는 변경하지 않았다.
- Knowledge Delta: 사용자 확정 외형은 PRODUCT·Notion에, 공유 원화와 균등 배율 소유자는 코드 안내에 반영했다. Penpot 동기화는 미완료로 남긴다.

- 최종 Godot parse 통과. main 통합 후 시설·손님 회귀는 stage1-auto-main-facilities.log·stage1-auto-main-customers.log에서 완료 문구와 exit 0을 다시 확인했다.
