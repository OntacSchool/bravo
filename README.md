# 🩺 Codex Bug Doctor

> **OpenAI Codex SDK** 를 사용해 코드의 버그를 자동으로 진단하고 고쳐주는 터미널 데모

---

## 🎬 데모 흐름

```
1. 버그가 6개 심어진 Python 파일을 화면에 보여줌
2. Codex SDK 로 에이전트를 실행 → 파일을 직접 수정
3. "의사의 소견서"(버그 리스트) 출력
4. 수정 후 코드 + unified diff 로 Before / After 비교
```

터미널 한 줄로 AI가 코드를 읽고 → 고치고 → 설명까지 해주는 장면을 볼 수 있습니다.

---

## ⚡ 빠른 시작

### 1. 사전 요구사항

| 항목 | 버전 |
|------|------|
| Python | 3.10 이상 |
| Node.js | 18 이상 (Codex CLI 실행에 필요) |
| OpenAI 계정 | Codex 접근 권한 필요 |

### 2. Codex CLI 설치

```bash
npm install -g @openai/codex
```

### 3. 이 저장소 클론 & Python 패키지 설치

```bash
git clone https://github.com/ontacschool/bravo.git
cd bravo
pip install -r requirements.txt
```

### 4. API 키 설정

```bash
cp .env.example .env
# .env 파일을 열어 OPENAI_API_KEY 값을 입력하세요
export OPENAI_API_KEY="sk-..."
```

### 5. 실행!

```bash
# 기본 데모 파일로 실행
python bug_doctor.py

# 내 파일로 실행
python bug_doctor.py --file path/to/my_script.py
```

---

## 🐛 심어진 버그 미리보기 (`demo/data_analyzer.py`)

| # | 함수 | 버그 | 증상 |
|---|------|------|------|
| 1 | `calculate_average` | `/ len(n) - 1` | 평균이 항상 1 낮게 나옴 |
| 2 | `find_max` | `val < max_val` (부호 반대) | 최댓값 대신 최솟값 반환 |
| 3 | `is_palindrome` | `[::-2]` (step 오류) | 회문 판별이 항상 틀림 |
| 4 | `fibonacci` | `sequence[:n+1]` (off-by-one) | 결과가 n+1개 반환됨 |
| 5 | `count_words` | `counts[word] == …` (`==` vs `=`) | 단어 카운트가 증가 안 됨 |
| 6 | `count_words` | `counts[word] = 0` (1이어야 함) | 새 단어가 0으로 시작됨 |

---

## 🔑 핵심 코드 (단 10줄)

```python
from openai_codex import Codex, Sandbox

with Codex() as codex:
    thread = codex.thread_start(
        model="codex-mini-latest",
        sandbox=Sandbox.workspace_write,   # 파일 쓰기 허용
    )
    result = thread.run("Find and fix all bugs in demo/data_analyzer.py")
    print(result.final_response)
```

---

## 💡 Codex SDK 핵심 개념

| 개념 | 설명 |
|------|------|
| `Codex()` | 로컬 Codex 앱 서버를 시작하는 컨텍스트 매니저 |
| `thread_start(model, sandbox)` | 새 에이전트 스레드 생성 |
| `Sandbox.read_only` | 파일 읽기만 허용 |
| `Sandbox.workspace_write` | 작업 디렉토리 내 쓰기 허용 |
| `Sandbox.danger_full_access` | 제한 없음 (주의) |
| `thread.run(prompt)` | 프롬프트 실행 → `.final_response` 로 결과 수신 |

---

## 📁 프로젝트 구조

```
bravo/
├── bug_doctor.py          # 🩺 메인 데모 스크립트
├── demo/
│   └── data_analyzer.py   # 🐛 버그가 심어진 환자 파일
├── requirements.txt
├── .env.example
└── README.md
```

---

## 🔗 참고 링크

- [OpenAI Codex 공식 문서](https://developers.openai.com/codex)
- [Codex SDK 레퍼런스](https://developers.openai.com/codex/sdk)
- [Codex 빠른 시작](https://developers.openai.com/codex/quickstart)
- [PyPI: openai-codex](https://pypi.org/project/openai-codex/)
