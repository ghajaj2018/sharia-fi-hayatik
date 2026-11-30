#!/bin/bash
# يرتّب ملفات «منار العاملين» المرفوعة حسب رقم السورة ويطبع الوارد والناقص
D=/home/claude/rushd/manar/pdf; mkdir -p $D
cd /mnt/user-data/uploads
for f in *.pdf; do
  t=$(pdfinfo "$f" 2>/dev/null | sed -n 's/^Title: *//p')
  case "$t" in "منار العاملين"*) ;; *) continue;; esac
  n=$(echo "$f" | sed -E 's/^[0-9a-f]{8}-([0-9]+)-.*/\1/')
  name=${t#*— }; name=${name// /-}
  out="$D/$(printf %03d $n)-$name.pdf"
  [ -e "$out" ] || cp "$f" "$out"
done
have=$(ls $D | cut -c1-3 | sed 's/^0*//;s/^$/0/' | sort -n | uniq)
echo "عدد الملفات: $(ls $D | wc -l)"
miss=""; for i in $(seq 1 114); do echo "$have" | grep -qx $i || miss="$miss $i"; done
echo "الناقص:$miss"; echo "عدد الناقص: $(echo $miss | wc -w)"
