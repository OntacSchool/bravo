#!/usr/bin/env python3
"""
SRT / Korail 빈 표 자동 확인 스크립트
설정 후 실행하면 주기적으로 새로고침하며 빈 좌석이 생기면 알림을 줍니다.
"""

import requests
import time
import json
import sys
from datetime import datetime

# ─────────────────────────────────────────────
# ★ 여기를 본인 정보로 수정하세요 ★
# ─────────────────────────────────────────────
CONFIG = {
    "srt": {
        "use": True,                  # SRT 사용 여부
        "id": "YOUR_SRT_ID",          # SRT 회원번호 또는 휴대폰번호
        "pw": "YOUR_SRT_PW",          # SRT 비밀번호
        "dep": "수서",                 # 출발역
        "arr": "부산",                 # 도착역
        "date": "20260521",           # 날짜 (YYYYMMDD)
        "time": "060000",             # 출발 시각 이후 (HHMMSS)
        "train_type": "00",           # 00=전체, SRT=17
    },
    "korail": {
        "use": True,                  # Korail 사용 여부
        "id": "YOUR_KORAIL_ID",       # 코레일 회원번호 또는 휴대폰번호
        "pw": "YOUR_KORAIL_PW",       # 코레일 비밀번호
        "dep": "서울",                 # 출발역
        "arr": "부산",                 # 도착역
        "date": "20260521",           # 날짜 (YYYYMMDD)
        "time": "060000",             # 출발 시각 이후 (HHMMSS)
        "train_type": "00",           # 00=전체, KTX=100, ITX=101
    },
    "interval": 5,                    # 새로고침 간격 (초)
}
# ─────────────────────────────────────────────

STATION_CODE_SRT = {
    "수서": "0551", "동탄": "0552", "평택지제": "0553",
    "천안아산": "0502", "오송": "0503", "대전": "0504",
    "김천구미": "0505", "동대구": "0506", "신경주": "0507",
    "울산": "0508", "부산": "0509",
}

STATION_CODE_KORAIL = {
    "서울": "0001", "용산": "0002", "영등포": "0003", "수원": "0015",
    "천안": "0025", "천안아산": "0496", "오송": "0480", "대전": "0010",
    "서대전": "0020", "김천구미": "0467", "동대구": "0030", "경주": "0035",
    "울산": "0493", "부산": "0040", "광명": "0447", "익산": "0050",
    "전주": "0055", "정읍": "0060", "광주송정": "0064", "목포": "0070",
    "순천": "0120", "여수EXPO": "0130",
}


class SRTChecker:
    BASE = "https://etk.srail.kr"
    HEADERS = {
        "User-Agent": "Mozilla/5.0",
        "Content-Type": "application/x-www-form-urlencoded; charset=UTF-8",
        "Referer": "https://etk.srail.kr/",
    }

    def __init__(self, cfg):
        self.cfg = cfg
        self.session = requests.Session()
        self.session.headers.update(self.HEADERS)
        self.logged_in = False

    def login(self):
        data = {
            "srchDvCd": "1",
            "srchDvNm": self.cfg["id"],
            "hmpgPwdCphd": self.cfg["pw"],
        }
        r = self.session.post(f"{self.BASE}/cmc/01/selectLoginInfo.do", data=data, timeout=10)
        if "로그아웃" in r.text or "logout" in r.text.lower():
            self.logged_in = True
            print("[SRT] 로그인 성공")
            return True
        print("[SRT] 로그인 실패 - ID/PW를 확인하세요")
        return False

    def search(self):
        dep_code = STATION_CODE_SRT.get(self.cfg["dep"], self.cfg["dep"])
        arr_code = STATION_CODE_SRT.get(self.cfg["arr"], self.cfg["arr"])
        data = {
            "chtnDvCd": "1",
            "arriveCode": arr_code,
            "dptDt": self.cfg["date"],
            "dptTm": self.cfg["time"],
            "dptRsStnCd": dep_code,
            "psgNum": "1",
            "seatAttCd": "015",
            "trnGpCd": self.cfg["train_type"],
            "tkInfoStrQty": "",
        }
        r = self.session.post(f"{self.BASE}/hpg/hra/01/selectScheduleList.do", data=data, timeout=10)
        return self._parse(r)

    def _parse(self, r):
        results = []
        try:
            data = r.json()
            for train in data.get("outDataSets", {}).get("dsOutput1", []):
                dep_time = train.get("dptTm", "")
                arr_time = train.get("arvTm", "")
                train_no = train.get("trnNo", "")
                normal = train.get("gnrmRsvPsbStr", "매진")    # 일반실
                first = train.get("sprmRsvPsbStr", "매진")     # 특실
                available = normal != "매진" or first != "매진"
                results.append({
                    "train": f"SRT {train_no}",
                    "dep": dep_time[:2] + ":" + dep_time[2:4],
                    "arr": arr_time[:2] + ":" + arr_time[2:4],
                    "normal": normal,
                    "first": first,
                    "available": available,
                })
        except Exception as e:
            print(f"[SRT] 파싱 오류: {e}")
        return results


class KorailChecker:
    BASE = "https://smart.letskorail.com"
    HEADERS = {
        "User-Agent": "Mozilla/5.0",
        "Content-Type": "application/x-www-form-urlencoded; charset=UTF-8",
    }

    def __init__(self, cfg):
        self.cfg = cfg
        self.session = requests.Session()
        self.session.headers.update(self.HEADERS)
        self.logged_in = False
        self.token = ""

    def login(self):
        data = {
            "Device": "AD",
            "Version": "190801001",
            "txtInputFlg": "2",
            "txtMemberNo": self.cfg["id"],
            "txtPwd": self.cfg["pw"],
        }
        r = self.session.post(f"{self.BASE}/classes/com.korail.talk.login.Login", data=data, timeout=10)
        try:
            j = r.json()
            if j.get("strResult") == "SUCC":
                self.token = j.get("strSvcCd", "")
                self.logged_in = True
                print("[Korail] 로그인 성공")
                return True
        except Exception:
            pass
        print("[Korail] 로그인 실패 - ID/PW를 확인하세요")
        return False

    def search(self):
        dep_code = STATION_CODE_KORAIL.get(self.cfg["dep"], self.cfg["dep"])
        arr_code = STATION_CODE_KORAIL.get(self.cfg["arr"], self.cfg["arr"])
        data = {
            "Device": "AD",
            "Version": "190801001",
            "radJobId": "1",
            "txtGoStart": dep_code,
            "txtGoEnd": arr_code,
            "txtGoAbrdDt": self.cfg["date"],
            "txtGoHour": self.cfg["time"],
            "txtPsgFlg_1": "1",  # 어른 1명
            "txtPsgFlg_2": "0",
            "txtPsgFlg_3": "0",
            "txtPsgFlg_4": "0",
            "txtPsgFlg_5": "0",
            "txtSeatAttCd_3": "015",
            "txtSeatAttCd_2": "000",
            "txtSeatAttCd_4": "015",
            "txtTrnGpCd": self.cfg["train_type"],
            "selGoTrain": self.cfg["train_type"],
        }
        r = self.session.post(
            f"{self.BASE}/classes/com.korail.talk.seatMovie.ScheduleView",
            data=data, timeout=10
        )
        return self._parse(r)

    def _parse(self, r):
        results = []
        try:
            j = r.json()
            for train in j.get("trn_infos", {}).get("trn_info", []):
                dep_time = train.get("dpt_tm", "")
                arr_time = train.get("arv_tm", "")
                train_no = train.get("trn_no", "")
                train_name = train.get("trn_clsf_nm", "")
                normal = train.get("gnrm_stl_psrm_rsvt_psbl_nm", "매진")
                first = train.get("spe_stl_psrm_rsvt_psbl_nm", "매진")
                available = "가능" in normal or "가능" in first
                results.append({
                    "train": f"{train_name} {train_no}",
                    "dep": dep_time[:2] + ":" + dep_time[2:4],
                    "arr": arr_time[:2] + ":" + arr_time[2:4],
                    "normal": normal,
                    "first": first,
                    "available": available,
                })
        except Exception as e:
            print(f"[Korail] 파싱 오류: {e}")
        return results


def alert(message):
    """터미널 벨 + 굵은 텍스트로 알림"""
    print("\a" * 5)  # 터미널 벨 소리
    print("\033[1;32m" + "=" * 60)
    print(f"  ★ 빈 표 발견! {message}")
    print("=" * 60 + "\033[0m")


def print_results(label, results):
    now = datetime.now().strftime("%H:%M:%S")
    found = [r for r in results if r["available"]]
    print(f"\n[{now}] {label} - 총 {len(results)}개 열차, 예약 가능: {len(found)}개")
    for r in results:
        status = "\033[1;32m[가능]\033[0m" if r["available"] else "[매진]"
        print(f"  {status} {r['train']}  {r['dep']}→{r['arr']}  일반:{r['normal']}  특실:{r['first']}")
    return found


def main():
    srt = SRTChecker(CONFIG["srt"]) if CONFIG["srt"]["use"] else None
    korail = KorailChecker(CONFIG["korail"]) if CONFIG["korail"]["use"] else None

    # 로그인
    if srt and not srt.login():
        srt = None
    if korail and not korail.login():
        korail = None

    if not srt and not korail:
        print("로그인에 성공한 서비스가 없습니다. CONFIG를 확인하세요.")
        sys.exit(1)

    print(f"\n{CONFIG['interval']}초 간격으로 새로고침합니다. 중지: Ctrl+C\n")

    try:
        while True:
            available_trains = []

            if srt:
                try:
                    results = srt.search()
                    found = print_results(
                        f"SRT {CONFIG['srt']['dep']}→{CONFIG['srt']['arr']} ({CONFIG['srt']['date']})",
                        results
                    )
                    available_trains.extend([f"SRT {r['train']} {r['dep']}" for r in found])
                except Exception as e:
                    print(f"[SRT] 조회 오류: {e}")

            if korail:
                try:
                    results = korail.search()
                    found = print_results(
                        f"Korail {CONFIG['korail']['dep']}→{CONFIG['korail']['arr']} ({CONFIG['korail']['date']})",
                        results
                    )
                    available_trains.extend([f"Korail {r['train']} {r['dep']}" for r in found])
                except Exception as e:
                    print(f"[Korail] 조회 오류: {e}")

            if available_trains:
                for t in available_trains:
                    alert(t)

            time.sleep(CONFIG["interval"])

    except KeyboardInterrupt:
        print("\n\n종료합니다.")


if __name__ == "__main__":
    main()
