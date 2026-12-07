# CES 회화 노트

갤럭시 S20 FE에서 CES 부스 회화를 연습하는 개인용 앱을 설계하고 있습니다. 첫 수업에서는 “누군가 로봇의 길을 막으면 어떻게 하나요?”를 영어로 묻고, 담당자의 답변을 들은 뒤 계속 기다리는지 다른 경로를 찾는지 되묻습니다. 현재 단계는 Flutter 구현 전이며, 브라우저에서 오프라인 학습 샘플을 체험할 수 있습니다.

<img src="app-design/character-poses/approved-poses/pose-board.png" alt="확정된 네 그림체의 강아지와 고양이 포즈 32컷" width="430">

## 확정한 디자인

- 홈에는 D안의 티켓 배치와 민트 색상을 사용합니다. 하단 탭은 상황·사전·복습·기록입니다.
- 캐릭터는 **02 골든 리트리버 실사풍, 03 잉크 드로잉, 04 어린 리트리버 실사풍, 05 처음 색연필풍**입니다. 그림체마다 강아지 4컷과 고양이 4컷으로 총 32컷입니다.
- 기기 날짜를 기준으로 네 그림체를 4일마다 섞어 하나씩 보여 줍니다. 같은 날 다시 열면 같은 그림체가 보이고, 다음 묶음의 첫날에도 전날 것과 겹치지 않게 합니다.

| 자료 | 용도 |
| --- | --- |
| [확정 캐릭터 한눈에 보기](app-design/character-poses/approved-poses/pose-board.png) · [그림체별 PDF](app-design/character-poses/approved-poses/pose-book.pdf) | 네 그림체와 포즈를 확인합니다. |
| [투명 PNG 32컷](app-design/character-poses/approved-poses/character-poses-32.zip) | Flutter에 사용할 최종 원본입니다. ZIP 안에서 그림체와 동물별로 나뉩니다. |
| [민트 티켓 홈 시안](app-design/mint-ticket-characters.png) | 홈의 배치와 색상 기준입니다. 이 화면에 예시로 그려진 캐릭터보다 위의 확정본이 우선합니다. |
| [AMR 첫 수업 데이터](lesson-demos/amr-obstacle-response/lesson.json) · [오프라인 연습 미리보기](lesson-demos/amr-obstacle-response/practice.html) | HTML 파일을 기기에 저장해 브라우저로 열면 블록 조립과 음성 듣기를 체험할 수 있습니다. 미리보기의 캐릭터는 확정 전 버전입니다. |

## 첫 구현 목표

1. Flutter Android 프로젝트에서 기존 수업 JSON과 음성 파일을 읽어 민트색 홈의 **연습 시작** 버튼으로 첫 수업에 진입합니다.
2. 한국어 의도를 보고 5개 블록을 조립합니다. 조건절을 앞에 둔 답도 인정합니다. 표현을 바꿔 내 문장을 만든 뒤 영어를 가리고 말합니다.
3. 담당자의 예상 답변을 듣고 후속 질문을 말합니다. 질문·답변·후속 질문은 각각 다시 들을 수 있고, 완료한 연습은 기기에 기록합니다.

**완료 기준**은 S20 FE의 비행기 모드에서 첫 대화를 끝까지 연습하고, 앱을 다시 열어 완료 기록을 확인하는 것입니다. 샘플 음성은 미국 영어 합성음입니다. 실제 원어민 녹음은 음성 출처를 따로 표시합니다.

첫 수업이 동작한 뒤 CES 용어 사전과 표현별 복습을 연결하고, 식당·쇼핑 대화를 추가합니다. 자유 입력 자동 번역과 현장 음성 통역은 후속 기능으로 둡니다.

## 저장소와 폴더 이름

새 저장소나 폴더를 만들거나 기존 이름을 바꿀 때에는 제안하는 이름·경로·용도를 먼저 공유하고 프로젝트 소유자의 승인을 받습니다. Flutter 프로젝트를 초기화할 때에도 자동으로 생성되는 버전 관리 대상 폴더를 함께 제시합니다.

## 시안에 사용한 자료

캐릭터 시안은 이미지 생성 도구로 제작하고 포즈와 표정을 수정했습니다. 상황 카드에 사용한 실사 사진의 촬영자는 Freek Wolsink(로봇 전시), Mahmoud Salem(식당), Ron Lach(매장)입니다. [로봇 사진](https://www.pexels.com/photo/blue-yaskawa-industrial-robot-in-showcase-display-34207369/) · [식당 사진](https://www.pexels.com/photo/woman-enjoying-salad-and-pasta-at-cafe-table-30709508/) · [매장 사진](https://www.pexels.com/photo/clothes-in-pastel-colors-hanging-on-a-clothing-rack-in-a-shop-8387119/)
