# GPT(Codex)로 이어서 작업하기

Codex는 ChatGPT의 코딩 도구입니다. 이 저장소의 `AGENTS.md`를 스스로 읽으므로 게임 규칙을 다시 설명하지 않아도 됩니다.
화면의 이름은 바뀔 수 있습니다. 공식 안내: https://learn.chatgpt.com/docs/environments/cloud-environments

## 처음 한 번만
1. ChatGPT의 Codex에서 **Settings > Codex Cloud > Environments > Create environment**를 엽니다.
2. GitHub를 연결하고 `Beomjun1101/jungle-food-web`을 고릅니다.
3. **Get started**를 누릅니다. 설치 방법을 묻거나 설치 스크립트 칸이 있으면 이 한 줄을 넣습니다.

   ```bash
   bash tools/dev/setup.sh
   ```
4. 설정 보고서를 확인하고 저장한 뒤 **Publish**를 누릅니다.

작업 중 인터넷은 기본으로 꺼져 있습니다. 설치가 끝난 뒤에는 꺼져 있어도 고치고 시험할 수 있습니다.

## 첫 메시지
새 작업을 열고 그대로 붙여 넣으세요.

> AGENTS.md와 docs/STATUS.md를 읽고, 최신 main에서 다음 할 일을 이어서 해줘. 시작하기 전에 무엇을 할지 한국어로 짧게 알려줘.

## 끝난 작업을 게임에 올리기
1. Codex가 풀 리퀘스트(변경 제안)를 만들면 GitHub에서 **Merge**를 누릅니다.
2. GitHub의 **Actions > Builds run**이 초록색인지 봅니다. 윈도우, 맥, 리눅스에서 실제로 켜 본 결과입니다.
3. **Actions > Publish site > Run workflow**를 누릅니다. 브라우저에서 켜 보고 오류가 없을 때만 사이트에 올라갑니다.

## Claude와 번갈아 쓸 때
- 같은 일을 동시에 시키지 마세요. 한쪽이 GitHub에 올린 다음 다른 쪽을 시작하세요.
- 넘길 때는 "최신 main을 받고 docs/STATUS.md부터 읽어"라고 하세요.
