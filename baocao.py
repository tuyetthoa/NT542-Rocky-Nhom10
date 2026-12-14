#!/usr/bin/env python3
"""Xuat bao cao HTML tu ket qua audit.
Dung: python3 baocao.py reports/sau.txt reports/baocao.html "13/12/2026 - sau khac phuc" """
import sys, re, os, html, datetime

NGAY, KY, CHO = "Xử lý ngay", "Xử lý kỳ tới", "Chờ quản trị viên xác nhận"
TC = {
 "1.1.2.1.4": ("Ensure noexec option set on /tmp partition",1,"Automated","Thêm noexec cho /tmp trong /etc/fstab rồi mount -o remount /tmp",KY),
 "1.5.8": ("Ensure kernel.randomize_va_space is configured",1,"Automated","Đặt kernel.randomize_va_space = 2 trong /etc/sysctl.d/",NGAY),
 "2.1.1": ("Ensure autofs services are not in use",1,"Automated","Gỡ autofs, hoặc stop và mask autofs.service",KY),
 "2.1.18": ("Ensure web server services are not in use",1,"Automated","Máy web cần nginx để chạy website: ghi nhận ngoại lệ, không khắc phục",CHO),
 "3.3.1.1": ("Ensure net.ipv4.ip_forward is configured",2,"Automated","Đặt net.ipv4.ip_forward = 0 trong /etc/sysctl.d/",KY),
 "3.3.1.18": ("Ensure net.ipv4.tcp_syncookies is configured",1,"Automated","Đặt net.ipv4.tcp_syncookies = 1 trong /etc/sysctl.d/",NGAY),
 "4.1.7": ("Ensure firewalld services and ports are configured",1,"Manual","Rà soát service, port và gỡ mục không cần",CHO),
 "5.1.4": ("Ensure sshd access is configured",1,"Automated","Khai báo AllowUsers hoặc AllowGroups cho sshd",CHO),
 "5.1.6": ("Ensure sshd Ciphers are configured",1,"Automated","Loại các cipher yếu qua crypto-policies",KY),
 "5.1.16": ("Ensure sshd MaxAuthTries is configured",1,"Automated","Đặt MaxAuthTries 4 hoặc thấp hơn",KY),
 "5.1.19": ("Ensure sshd PermitEmptyPasswords is disabled",1,"Automated","Đặt PermitEmptyPasswords no",NGAY),
 "5.1.20": ("Ensure sshd PermitRootLogin is disabled",1,"Automated","Đặt PermitRootLogin no",NGAY),
 "5.3.2.1.1": ("Ensure password failed attempts lockout is configured",1,"Automated","Đặt deny = 5 hoặc thấp hơn trong faillock.conf",NGAY),
 "5.3.2.2.2": ("Ensure password length is configured",1,"Automated","Đặt minlen = 14 trong cấu hình pwquality",KY),
 "5.3.2.2.3": ("Ensure password complexity is configured",1,"Manual","Đặt minclass hoặc các credit theo chính sách",CHO),
 "5.4.1.1": ("Ensure password expiration is configured",1,"Automated","Đặt PASS_MAX_DAYS 365 và cập nhật bằng chage",KY),
 "6.1.1": ("Ensure AIDE is installed",1,"Automated","Cài aide và khởi tạo cơ sở dữ liệu",KY),
 "6.2.1.1": ("Ensure journald service is active",1,"Automated","Khởi động systemd-journald",NGAY),
 "6.2.3.2": ("Ensure rsyslog service is enabled and active",1,"Automated","Enable và start rsyslog",NGAY),
 "6.2.3.5": ("Ensure rsyslog logging is configured",1,"Manual","Rà soát quy tắc ghi log, cấu hình máy nhận log tập trung nếu có",CHO),
 "6.2.4.1": ("Ensure access to all logfiles has been configured",1,"Automated","Chỉnh quyền và chủ sở hữu file trong /var/log",NGAY),
 "7.1.5": ("Ensure access to /etc/shadow is configured",1,"Automated","chown root:root và chmod 0000 /etc/shadow",NGAY),
 "7.1.13": ("Ensure SUID and SGID files are reviewed",1,"Manual","Rà soát danh sách file SUID/SGID, gỡ bit ở file không cần",CHO),
}
MAU = {"PASS":"#d7f0d7","PASS có điều kiện":"#fff1c2","FAIL":"#f8d0d0","ERROR":"#e2d5f0"}
e = html.escape

if len(sys.argv) < 2: sys.exit(__doc__)
log = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else "baocao.html"
luc = sys.argv[3] if len(sys.argv) > 3 else datetime.datetime.fromtimestamp(os.path.getmtime(log)).strftime("%d/%m/%Y %H:%M")

dong = re.compile(r"^\s*(\d+(?:\.\d+)+)\s+(web|db)\s+.*?\s+(PASS có điều kiện|PASS co dieu kien|PASS|FAIL|ERROR)\s*$")
kq = {}
for line in open(log, encoding="utf-8", errors="replace"):
    m = dong.match(re.sub(r"\x1b\[[0-9;]*m", "", line))
    if m:
        st = "PASS có điều kiện" if m[3] == "PASS co dieu kien" else m[3]
        kq[(m[1], m[2])] = st
if not kq: sys.exit("Khong doc duoc ket qua nao trong " + log)

rows = sorted(kq.items(), key=lambda r: ([int(x) for x in r[0][0].split(".")], r[0][1] != "web"))
tong = len(rows)
dem = {k: list(kq.values()).count(k) for k in MAU}
def info(i): return TC.get(i, (i, "?", "?", "", CHO))

def bang(dau, ds):
    h = "<table><tr>" + "".join(f"<th>{d}</th>" for d in dau) + "</tr>"
    for cells, st in ds:
        h += f"<tr style='background:{MAU[st]}'>" + "".join(f"<td>{e(str(c))}</td>" for c in cells) + "</tr>"
    return h + "</table>"

h = ["<!doctype html><html lang='vi'><head><meta charset='utf-8'><title>Báo cáo CIS</title><style>"
     "body{font-family:Arial,sans-serif;max-width:1100px;margin:24px auto;padding:0 16px}"
     "table{border-collapse:collapse;width:100%;margin-bottom:16px}td,th{border:1px solid #bbb;padding:6px 8px;text-align:left;font-size:14px}th{background:#eee}"
     "</style></head><body><h1>Báo cáo đánh giá cấu hình theo CIS</h1>",
     f"<p><b>Máy:</b> {e(', '.join(sorted({m for _, m in kq}, reverse=True)))}<br><b>Thời điểm kiểm tra:</b> {e(luc)}<br><b>Tài liệu:</b> CIS Rocky Linux 10 Benchmark v1.0.0</p>",
     "<h2>1. Tóm tắt thực trạng</h2>",
     bang(["Kết luận","Số mục"], [((k, v), k) for k, v in dem.items()]),
     f"<p>Tổng {tong} mục. Tỷ lệ đạt: <b>{dem['PASS']*100/tong:.1f}%</b>; tính cả đạt có điều kiện: <b>{(dem['PASS']+dem['PASS có điều kiện'])*100/tong:.1f}%</b></p>",
     "<h2>2. Mục không đạt hoặc cần theo dõi</h2>"]
for nhom in (NGAY, KY, CHO):
    ds = [((i, m, st, info(i)[3]), st) for (i, m), st in rows
          if st != "PASS" and (CHO if st == "ERROR" else info(i)[4]) == nhom]
    h.append(f"<h3>{nhom} ({len(ds)})</h3>")
    h.append(bang(["ID","Máy","Kết quả","Cách khắc phục"], ds) if ds else "<p>Không có.</p>")
h.append("<h2>3. Tiêu chí Manual cần quản trị viên rà soát</h2>")
h.append(bang(["ID","Tên","Máy","Kết quả"], [((i, info(i)[0], m, st), st) for (i, m), st in rows if info(i)[2] == "Manual"]))
h.append("<h2>4. Chi tiết từng tiêu chí</h2>")
h.append(bang(["ID","Tên","Level","Loại","Máy","Kết quả","Cách khắc phục"],
    [((i, info(i)[0], info(i)[1], info(i)[2], m, st, info(i)[3]), st) for (i, m), st in rows]))
open(out, "w", encoding="utf-8").write("".join(h) + "</body></html>")
print(f"Da tao {out}: {tong} muc | " + " | ".join(f"{k}: {v}" for k, v in dem.items()))
