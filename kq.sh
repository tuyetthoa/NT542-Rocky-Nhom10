# Chuan hoa ket qua audit thanh dong KQ|ID|may|trang thai|ghi chu
kq_map() {
  case "${1^^}" in
    PASS) echo "PASS" ;;
    PASS*|"DAT MOT PHAN") echo "PASS có điều kiện" ;;
    FAIL*) echo "FAIL" ;;
    *) echo "ERROR" ;;
  esac
}
kq() { echo "KQ|$1|$2|$(kq_map "$3")|$4"; }
