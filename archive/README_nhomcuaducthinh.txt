SCRIPT NHOM B - Dao Duc Thinh (5.4.1.1, 5.3.2.1.1, 5.3.2.2.2, 5.3.2.2.3, 2.1.1, 2.1.18)

Vi tri tren may control: ~/cis/<ID>/audit.sh va ~/cis/<ID>/fix.sh
Can san: ~/cis/kq.sh (ham kq), ~/.ssh/config co Host web va Host db, sudo khong hoi mat khau tren may dich.

AUDIT (chi doc, chay tu control qua SSH, moi may mot dong KQ|ID|may|ket qua|ghi chu)
  bash ~/cis/5.4.1.1/audit.sh             # ca web va db
  HOSTS=db bash ~/cis/5.4.1.1/audit.sh    # chi mot may
  bash ~/cis/audit_nhomB.sh               # ca 6 tieu chi cua nhom B

KHAC PHUC (sua may dich, co sao luu, hoi xac nhan; them -y de bo qua cau hoi)
  bash ~/cis/5.4.1.1/fix.sh db
  bash ~/cis/5.4.1.1/fix.sh db -y

Ket qua script tra cho ham kq: PASS, PASS_DK (-> "PASS co dieu kien"), FAIL, ERROR.

Luu y khi demo:
- 2.1.18 tren may web: bao FAIL kem ghi chu "chap nhan". fix.sh tu choi chay tren web vi go web server
  se lam ngung website. Doi danh sach may duoc phep bang bien APPROVED_WEB (mac dinh: web).
- 5.3.2.2.3 la tieu chi Manual: chua cau hinh -> FAIL, da cau hinh -> PASS co dieu kien (can doi chieu chinh sach).
- 5.3.2.1.1 sua PAM: giu san mot phien SSH vao may dich truoc khi chay fix.sh. Mo khoa tai khoan bi khoa:
  sudo faillock --user <ten> --reset
- Sau khi demo, khoi phuc bang cac tep .bak.<thoi gian> do fix.sh tao (login.defs, faillock.conf, pwquality.conf),
  xoa /etc/security/pwquality.conf.d/50-pwlength.conf, 50-pwcomplexity.conf va chay
  sudo authselect disable-feature with-faillock neu can tra may ve hien trang.
