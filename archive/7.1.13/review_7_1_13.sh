# Ra soat (chi doc): quyen, package so huu, rpm -V
list() { find / -xdev -type f \( -perm -4000 -o -perm -2000 \) -print0 2>/dev/null; }
echo "File SUID/SGID va quyen han:"
list | xargs -0 -r ls -l
echo
echo "Package so huu (file khong co package se bao 'not owned'):"
list | xargs -0 -r rpm -qf | sort | uniq -c
echo
echo "rpm -V cac package do (khong in gi = khong lech):"
list | xargs -0 -r rpm -qf 2>/dev/null | grep -v 'not owned' | sort -u | xargs -r rpm -V
echo "rpm -V exit=$?"
