---
id: TS-20261127-01
status: resolved
area: first-stage-progression
root-cause-confidence: proven
evidence-source: repo-evidenced
affected-paths: [src/game/progression/quest_rules.gd, src/game/progression/drink_rules.gd, tests/integrations/progress_store_test.gd]
---

# 구매 후보 소진과 빈캔 부족

기존 저장의 정상 진행에서 물과 녹차를 10개씩 구매한 뒤 빈캔 15개로 쓰레기통을 설치하고 5개로 이온음료를 해금한다. 이온음료를 5번 구매하면 세 음료가 모두 강화 한도에 이른다. 확인한 저장은 골드 1,904, 다음 구매가 165, 보유 빈캔 5개였다. 가장 싼 다음 음료 해금에는 8개가 들고 자동 자판기에는 10개가 든다. 쓰레기통만으로는 빈캔이 생기지 않아 수색하거나 저장을 다시 열어도 진행을 재개할 수 없었다.

지금은 다음 음료를 뽑을 길이 없으면 세션이 지불 가능한 해금, 자동 자판기, 바닥에 있는 빈캔과 받을 보상을 확인한다. 대안이 없으면 HUD에서 실제 부족분만 받을 수 있다. 위 저장에서는 빈캔 3개를 수령한 뒤 8개로 다음 음료를 해금할 수 있다. 수령 직후 다시 계산하기 때문에 같은 상태에서 중복 지급되지 않는다.

재현과 복구, 이전 저장의 재진입은 `godot --headless --path . --script res://tests/integrations/progress_store_test.gd`로 검증한다. 입력·표시는 [목표 HUD](../../src/features/quests/quest_hud.gd), 지급 조건은 [퀘스트 규칙](../../src/game/progression/quest_rules.gd)이 소유한다.
