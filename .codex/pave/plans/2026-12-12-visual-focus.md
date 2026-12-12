# 여덟 장소의 시선과 조작부 구별

- 사용자 확정 · 구현 — 시선이 배경에 분산되는 문제를 조사하고 재설계한다. 조작 반응을 살리고 잔무늬와 설명을 줄인다.
- owner-found · repo-evidenced — docs/04-design-rules.md, DESIGN.md, src/shared/ui/themes/play_theme.tres:296·337, src/features/play/stage_view.gd:123·134의 이미지 구획·선택 표시, parking_view.gd:10과 play.gd:1382의 기존 배경 연결을 유지한다. 제품 규칙·코드·테스트·테마 값은 수정하지 않는다. 새 기능이나 미결 결정은 없다.
- 판단 · agent-assumed — 플레이어가 진입하면 기계와 손을, 구매할 때는 상품과 투입구를 먼저 읽을 수 있게 중앙의 강한 윤곽과 밝은 장식을 가장자리로 옮기거나 생략한다. 시간대와 장소는 큰 모양과 색으로 보존한다. 눈동자 추적과 실제 조작 시간을 측정한 것으로 해석하지 않는다.
- [x] assets/stages/places.png의 여섯 배경을 기존 2열 3행 구획에 맞춘다. Godot 창에서 tests/features/campaign_test.gd로 간판과 배경 분리·경계 누출·진열·도감·엔딩을 확인한다.
- [x] assets/parking/background.png와 assets/penpot/cd444aaf-0d8c-801b-8008-ce975c423d25.png의 배경 밀도를 조절한다. 기존 벤치·차량·주차 표지·골목·바닥 위치를 보존한다. 같은 방식으로 parking_test.gd, vending_display_test.gd와 공유 화면을 점검한다.
- [x] DESIGN.md와 design/README.md에 적용 근거·원본 상태를 기록한다. Penpot 원본을 대조하고 반영 범위를 남긴다. 프로젝트 외부에 검수용 전후 비교와 출처를 제공한다.
- [x] Godot 4.7 --headless --editor --path . --import, --headless --path . --script res://tests/{features,integrations}/*_test.gd 각각, --headless --editor --path . --quit 및 git diff --check를 통과한다. 그림 자체에 신규 동작 테스트는 추가하지 않는다. 두 로컬 내보내기 프리셋과 macOS 기동을 검증한다. 원격 전송은 제외한다.

## 검증과 인계

- 1280×720 실제 화면에서 여덟 장소의 간판·진열창·수색 위치를 대조했다. 위·좌측 틈·우측 배경 표본에서 4픽셀 간격의 평균 밝기 차이가 장소별 약 41~84% 감소했다. 플레이어의 주목도·오클릭은 측정하지 않았다.
- Penpot 파일 ID를 대조하고 02의 메인과 05의 주차장 배경 두 곳을 갱신했다. 01의 기존 플레이 인스턴스 연결 및 새 편집 탭의 구도 보드 일곱 개를 확인했다. 기준·근거와 기존 미동기화 범위는 DESIGN.md와 design/README.md에 기록했다. 모듈 소유권·검증 경로 변경은 없다.
- Godot 4.7 임포트·테스트 27개·에디터 종료 검사와 실제 창 검수를 수행했다. macOS 앱 서명 및 두 ZIP 무결성을 확인했다. macOS 창 실행 180프레임은 정상 종료했다. 내보낸 앱의 별도 headless 자동 종료에서 neon_stroll_loop.wav 해제 오류가 간헐적으로 관찰됐다. Windows 네이티브 실행은 확인하지 못했다.
