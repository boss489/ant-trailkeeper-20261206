# 개미 길잡이 / Ant Trailkeeper

독립형 Godot 4.7 Web 게임. 세 마리의 개미가 7×7 땅굴에서 먹이를 찾아 둥지로 돌아오도록 길목의 흔적을 보강합니다.

## 실행

- Godot 4.7.2에서 이 폴더의 `project.godot`를 열고 F6/F5로 실행합니다.
- Web: 이 폴더에서 `python3 -m http.server 8769 --directory docs`를 실행한 뒤 `http://127.0.0.1:8769/`에 접속합니다. `file://`로 열지 마세요.
- 재빌드: `godot --headless --editor --path . --quit` 다음 `godot --headless --path . --export-release Web docs/index.html`. Web preset은 threads/extensions를 사용하지 않습니다.

## 규칙과 조작

24턴 동안 식량 8개를 둥지로 가져오면 성공합니다. 3개 지도는 차례로 열리며 브라우저 사용자 저장소에 진척이 보존됩니다. 먹이는 출처마다 6개이며 개미 3마리는 자율 이동합니다. 매 턴 빈 칸 최대 2회 표시할 수 있고 같은 칸 중복 강화도 가능합니다. 잉크 12개에서 시작하여 한 번에 1개 소비, 세 턴마다 2개 회복(상한 12); 흔적은 최대 세기 3, 개미 이동 뒤 매 턴 1씩 희미해집니다. 먹이를 든 개미는 둥지로 본능적으로 돌아오고, 빈 개미는 냄새와 가까운 먹이를 따릅니다. 흔적이 없으면 빈 개미는 격턴으로 주저합니다.

- 마우스/터치: 빈 칸 탭으로 강화, 큰 **다음 턴** 버튼. 둥지·먹이·바위는 표시할 수 없습니다.
- 키보드: 방향키로 칸 이동, Space로 강화, Enter로 다음 턴/시작, R로 재시작. 지도 선택에서 좌우 방향키 또는 1–3.
- 게임 화면의 **소리**, **모션** 버튼으로 음향과 개미 보간을 끌 수 있습니다. 오디오는 브라우저의 사용자 동작 이후에만 재생될 수 있습니다.
- 전략 예: 첫 지도에서 둥지 왼쪽 `(2,3)`과 그 위 `(2,2)`를 반복 보강하세요. `tests/model_test.gd`의 `guide_cells()` 기반 정책은 세 지도를 모두 클리어합니다.

## 검증 증거

- `godot --headless --editor --path . --quit`: exit 0, import 완료.
- `godot --headless --path . --script res://tests/model_test.gd`: exit 0, `PASS: all deterministic model checks`; 지도 0/1/2는 각 9개 배달, 21/15/21턴에 성공. 첫 지도 무표시 전략은 24턴에 6개 배달로 실패. 초기 자원, 2회 한도, 같은 칸 강화, 감쇠, 잉크 재충전, 식량 보존, 결정적 재생도 검사합니다.
- `godot --headless --path . --export-release Web docs/index.html`: exit 0, `.html`, `.js`, `.wasm`, `.pck` 생성. 스레드 없는 Web 빌드.
- Chromium 브라우저에서 HTTP로 로드: 데스크톱 1280×800과 모바일 뷰포트 390×844. 제목→도움말→게임, 셀 클릭 후 턴 진행, 24턴 실패, 8개 성공, 다시 시작, 새로고침 뒤 지도 02 잠금 해제를 확인했습니다. 데스크톱 Enter 키 입력은 턴 00→01로 진행했습니다. `artifacts/`의 PNG는 각 실제 Web 캔버스 캡처입니다.
- 모바일 검증은 터치 크기의 화면에서 브라우저 클릭 입력을 사용했습니다. CDP `Input.dispatchTouchEvent`는 도구 데몬의 5초 timeout을 두 차례 반환하여 물리 터치 이벤트 경로는 별도로 입증하지 못했습니다. 모바일 버튼은 터치 화면에서 보이며 주요 버튼 높이는 최소 약 44px입니다.
- `fc-query`는 번들 Gowun Dodum 폰트의 U+AC00–U+D7A3 한글 음절 범위를 확인했습니다. 실제 Web 캔버스의 한글 렌더링은 캡처를 확인했습니다.

## 파일과 출처

`model.gd`는 결정적 규칙, `main.gd`와 `main.tscn`은 원본 절차적 그림·사운드·UI, `tests/model_test.gd`는 자동 테스트, `export_presets.cfg`와 `docs/`는 로컬 Web 내보내기입니다. `ART_DIRECTION.md`는 구현 전 시각 원칙과 출처를 기록합니다. 유일한 외부 에셋인 `assets/GowunDodum-Regular.ttf`는 Google Fonts의 Gowun Dodum이고 `assets/OFL.txt`의 SIL OFL 1.1 조건을 따릅니다. 화면 캡처는 `artifacts/desktop-title.png`, `desktop-gameplay.png`, `desktop-progress.png`, `mobile-title.png`, `mobile-tutorial.png`, `mobile-gameplay.png`, `mobile-win.png`, `mobile-loss.png`입니다.
