"""يضيف لكل دائرة آية سطرَ بداية نصّها (العنصر الرابع في markers) وفق تخطيط طبعة المدينة الثابت:
قبل الآية الأولى من كل سورة سطر اسم السورة ثم سطر البسملة (إلا التوبة)، وقد يقع أحدهما أو كلاهما
في آخر الصفحة السابقة. الاستعمال: python3 ayah_starts.py out/ayah_boxes.json"""
import json, sys
C = [7,286,200,176,120,165,206,75,129,109,123,111,43,52,99,128,111,110,98,135,112,78,118,64,77,227,93,88,69,60,34,30,73,54,45,83,182,88,75,85,54,53,89,59,37,35,38,29,18,45,60,49,62,55,78,96,29,22,24,13,14,11,11,18,12,12,30,52,52,44,28,28,20,56,40,31,50,40,46,42,29,19,36,25,22,17,19,26,30,20,15,21,11,8,8,19,5,8,8,11,11,8,3,9,5,4,7,3,6,3,5,4,5,6]
SEQ = [(s + 1, a) for s in range(114) for a in range(1, C[s] + 1)]

def main(path):
    D = json.load(open(path)); i = 0; bad = []
    for p in range(1, 605):
        d = D[str(p)]; M = d['markers']; last = len(d['rows']) - 1
        for k, m in enumerate(M):
            s, a = SEQ[i]; i += 1
            L = m[2]
            if p <= 2:
                sr = 0 if k == 0 else M[k - 1][2]
                if k > 0 and a == 1: sr = M[k - 1][2] + 1
            elif a == 1:
                need = 1 if s == 9 else 2           # اسم السورة + البسملة
                if k == 0:
                    prev = D[str(p - 1)]
                    used = (len(prev['rows']) - 1) - prev['markers'][-1][2]
                    sr = max(0, need - used)
                else:
                    sr = M[k - 1][2] + 1 + need
            else:
                sr = 0 if k == 0 else M[k - 1][2]
            if sr > L: bad.append((p, s, a))
            m[3:] = [sr]
    assert i == 6236 and not bad, bad
    json.dump(D, open(path, 'w'), separators=(',', ':'))
    print('ok', i)

if __name__ == '__main__':
    main(sys.argv[1])
