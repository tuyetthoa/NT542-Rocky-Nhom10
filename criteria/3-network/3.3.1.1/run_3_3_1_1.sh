#!/usr/bin/env bash
source ${ROOT:-$HOME/cis}/lib/kq.sh
# Dieu phoi danh gia va khac phuc tieu chi 3.3.1.1 tu may control
# Dung: run_3_3_1_1.sh baseline
#       run_3_3_1_1.sh remediate                       (dry-run, khong doi gi)
#       run_3_3_1_1.sh remediate --apply --admin TEN   (khac phuc that)
DIR="$(cd "$(dirname "$0")" && pwd)"
HOSTS=("web:172.31.26.179" "db:172.31.25.237")
SSH=(ssh -i "$HOME/.ssh/labsuser.pem" -o StrictHostKeyChecking=no -o ConnectTimeout=10)
TS="$(date +%Y%m%d_%H%M%S)"
mkdir -p "$DIR/reports"

rcmd()    { local ip="$1"; shift; "${SSH[@]}" -n "rocky@$ip" "$@"; }
rscript() { "${SSH[@]}" "rocky@$1" 'sudo bash -s' < "$2"; }

audit_one() {
  local ip="$1" run all def out cv cf
  run="$(rcmd "$ip" 'sysctl -n net.ipv4.ip_forward')"
  all="$(rcmd "$ip" 'sysctl -n net.ipv4.conf.all.forwarding')"
  def="$(rcmd "$ip" 'sysctl -n net.ipv4.conf.default.forwarding')"
  out="$(rscript "$ip" "$DIR/audit_3_3_1_1.sh")"
  cv="$(grep -m1 -Po 'net\.ipv4\.ip_forward = \K[0-9]+' <<< "$out")"
  cf="$(grep -m1 -A1 'is set in' <<< "$out" | tail -1 | tr -d ' "')"
  echo "$run|$all|$def|${cv:-none}|${cf:--}"
}

verdict() {  # run all def cv
  if [ -z "$1" ]; then echo "KHONG DOC DUOC|Kiem tra SSH"
  elif [ "$1" != 0 ] || [ "$2" != 0 ] || [ "$3" != 0 ]; then echo "FAIL|Cho admin xac nhan"
  elif [ "$4" = 0 ]; then echo "PASS|Khong can xu ly"
  elif [ "$4" = none ]; then echo "DAT MOT PHAN|Xu ly ky toi, can admin xac nhan"
  else echo "FAIL|Cho admin xac nhan"; fi
}

health_one() {  # name ip
  local name="$1" ip="$2" out
  out="$(rscript "$ip" "$DIR/health_${name}.sh")"
  if [ "$name" = web ]; then
    [ "$(grep -c 'HTTP 200' <<< "$out")" = 3 ] && grep -q 'nginx=active php-fpm=active' <<< "$out" \
      && grep -q db_port_open <<< "$out" && echo OK || echo LOI
  else
    grep -q 'mariadb=active' <<< "$out" && grep -q db_port_open <<< "$out" && echo OK || echo LOI
  fi
}

report() {
  echo "| May | ip_forward | all | default | Gia tri trong tep | Tep | Ket qua | Huong xu ly | Dich vu |"
  echo "|---|---|---|---|---|---|---|---|---|"
  for h in "${HOSTS[@]}"; do
    n="${h%%:*}"; ip="${h##*:}"
    IFS='|' read -r r a d cv cf <<< "$(audit_one "$ip")"
    IFS='|' read -r v act <<< "$(verdict "$r" "$a" "$d" "$cv")"
    echo "| $n | $r | $a | $d | $cv | $cf | $v | $act | $(health_one "$n" "$ip") |"
  done
}

kq_all() {
  for h in "${HOSTS[@]}"; do
    n="${h%%:*}"; ip="${h##*:}"
    IFS='|' read -r r a d cv cf <<< "$(audit_one "$ip")"
    IFS='|' read -r v act <<< "$(verdict "$r" "$a" "$d" "$cv")"
    kq 3.3.1.1 "$n" "$v" "ip_forward=$r, file=$cv"
  done
}

case "$1" in
  audit) kq_all ;;
  baseline)
    { echo "Baseline 3.3.1.1 luc $(date '+%F %T')"; echo; report; } | tee "${ROOT:-$HOME/cis}/results/baseline_$TS.md" ;;
  remediate)
    shift; APPLY=0; ADMIN=""
    while [ $# -gt 0 ]; do
      case "$1" in --apply) APPLY=1 ;; --admin) ADMIN="$2"; shift ;; esac
      shift
    done
    if [ "$APPLY" = 1 ] && [ -z "$ADMIN" ]; then echo "Can --admin TEN de xac nhan khac phuc"; exit 1; fi
    {
      echo "Khac phuc 3.3.1.1 luc $(date '+%F %T') - che do: $([ "$APPLY" = 1 ] && echo "AP DUNG, admin $ADMIN" || echo DRY-RUN)"
      for h in "${HOSTS[@]}"; do
        n="${h%%:*}"; ip="${h##*:}"
        echo; echo "## $n ($ip)"
        IFS='|' read -r r a d cv cf <<< "$(audit_one "$ip")"
        IFS='|' read -r v act <<< "$(verdict "$r" "$a" "$d" "$cv")"
        echo "Truoc: ip_forward=$r, gia tri trong tep=$cv, ket qua=$v, dich vu=$(health_one "$n" "$ip")"
        if [ "$v" = PASS ]; then echo "Da dat, bo qua"; continue; fi
        if [ "$APPLY" = 0 ]; then
          echo "Se lam: (1) chu thich cac dong ip_forward khac 0, hien co:"
          rcmd "$ip" "sudo grep -rnE '^\s*net\.ipv4\.ip_forward\s*=\s*[1-9]' /etc/sysctl.conf /etc/sysctl.d/ 2>/dev/null || echo '(khong co dong nao khac 0)'"
          echo "        (2) them 'net.ipv4.ip_forward = 0' vao /etc/sysctl.d/60-ipv4_sysctl.conf neu chua co"
          echo "        (3) nap lai bang sysctl --system"
        else
          rscript "$ip" "$DIR/remediate_3_3_1_1.sh" >/dev/null
          rcmd "$ip" 'grep -qs "^net.ipv4.ip_forward = 0$" /etc/sysctl.d/60-ipv4_sysctl.conf || printf "%s\n" "net.ipv4.ip_forward = 0" | sudo tee -a /etc/sysctl.d/60-ipv4_sysctl.conf >/dev/null; sudo sysctl --system >/dev/null'
          IFS='|' read -r r2 a2 d2 cv2 cf2 <<< "$(audit_one "$ip")"
          IFS='|' read -r v2 act2 <<< "$(verdict "$r2" "$a2" "$d2" "$cv2")"
          echo "Sau: ip_forward=$r2, gia tri trong tep=$cv2 ($cf2), ket qua=$v2, dich vu=$(health_one "$n" "$ip")"
          echo "$(date '+%F %T') | admin=$ADMIN | $n | $v -> $v2" >> "${ROOT:-$HOME/cis}/results/admin_log.txt"
        fi
      done
    } | tee "${ROOT:-$HOME/cis}/results/remediate_$TS.md" ;;
  *) echo "Dung: $0 baseline | remediate [--apply --admin TEN]"; exit 1 ;;
esac
