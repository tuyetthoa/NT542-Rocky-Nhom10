#!/usr/bin/env bash
# Chay audit 6 tieu chi cua nhom B (Dao Duc Thinh) tren web va db, in cac dong KQ|...
# Cach dung: ~/cis/audit_nhomB.sh            (ca hai may)
#            HOSTS=db ~/cis/audit_nhomB.sh    (chi mot may)
for id in 5.4.1.1 5.3.2.1.1 5.3.2.2.2 5.3.2.2.3 2.1.1 2.1.18; do
  bash ~/cis/"$id"/audit.sh
done
