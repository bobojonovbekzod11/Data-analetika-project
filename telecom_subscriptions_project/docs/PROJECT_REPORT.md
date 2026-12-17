# Telecom & Subscriptions: T-SQL yordamida ma'lumotlar tahlili

**Kurs:** Data Analytics (10-sinf, IT)
**Vosita:** Microsoft SQL Server, T-SQL
**Davr:** 2025-yil | **Valyuta:** O'zbekiston so'mi

---

## 1. Kirish

Telekommunikatsiya kompaniyalari uchun eng muhim savol: *mijozlar kimlar, ular qancha to'laydi va nega ketib qoladi?* Obunaga asoslangan biznesda yangi mijoz jalb qilish mavjud mijozni saqlab qolishdan qimmatroq. Shu sababli bu loyihada obunalar, to'lovlar, foydalanish va qo'llab-quvvatlash ma'lumotlari T-SQL bilan tahlil qilinadi.

## 2. Maqsad va savollar

**Asosiy maqsad:** daromadni oshirish va mijozlar ketishini (churn) kamaytirish uchun ma'lumotga asoslangan tavsiyalar berish.

Javob izlangan savollar:
1. Daromad oylar kesimida qanday o'zgardi?
2. Qaysi tariflar eng foydali, qaysilarida mijozlar ko'proq ketadi?
3. Mijozlar nega ketadi va qaysi guruhlar xavf ostida?
4. To'lov muammolari qancha daromadni yo'qotadi?
5. Qaysi mijozlarga tarifni yangilashni (upsell) taklif qilish mumkin?

## 3. Ma'lumotlar

Ma'lumotlar bazasi `TelecomSubscriptionsDB` 7 ta jadvaldan iborat (batafsil sxema `README.md` da).

| Ko'rsatkich | Qiymat |
|---|---|
| Mijozlar | 1200 (88% Individual, 12% Business) |
| Obunalar | 1813 (faol: 1475, bekor qilingan: 338) |
| To'lovlar | 13 898 |
| Oylik foydalanish yozuvlari | 13 031 |
| Murojaatlar | 1312 |

**Muhim:** ma'lumotlar sintetik (Python bilan yaratilgan, `seed=42`). Ular real hayotdagi qonuniyatlarga o'xshatib tuzilgan, lekin haqiqiy kompaniya natijalari emas. Shuning uchun xulosalar *shu ma'lumot to'plami uchun* amal qiladi.

**Daromad ta'rifi:** `Paid` va `Late` to'lovlar yig'indisi. `Failed` to'lovlar yo'qotilgan daromad sifatida alohida hisoblanadi.

**Churn ta'rifi:** `status = 'Cancelled'` bo'lgan obunalarning ulushi. Mijoz darajasida: faol obunasi qolmagan mijoz.

## 4. Metodologiya

1. **Loyihalash:** 3NF ga yaqin sxema, PRIMARY KEY, FOREIGN KEY va CHECK cheklovlari, indekslar.
2. **Ma'lumot sifati:** `09_data_quality_checks.sql` (status va sana mosligi, dublikatlar, NULL lar).
3. **Tahlil:** 16 ta so'rov (JOIN, CTE, rekursiv CTE, oyna funksiyalari, PIVOT, CROSS APPLY).
4. **Qayta ishlatish:** 2 ta view, 1 ta funksiya, 2 ta saqlanadigan protsedura.
5. **Vizualizatsiya:** natijalar grafiklar bilan ko'rsatildi (`charts/`).

## 5. Natijalar

### 5.1. Umumiy ko'rsatkichlar

- Umumiy daromad: **1 377 501 000 so'm** (~1,38 mlrd so'm).
- Muvaffaqiyatsiz to'lovlar sababli yo'qotilgan: **63 002 000 so'm** (~4,4%).
- Obuna darajasida churn: **18.64%**, mijoz darajasida: **14.17%**.
- O'rtacha ARPU (bitta obuna, bir oy): **103 509 so'm**.
- O'rtacha mamnunlik bahosi: **3.01 / 5**.

### 5.2. Daromad dinamikasi (Q2)

![Oylik daromad](../charts/01_monthly_revenue.png)

Daromad yanvarda 82,4 mln so'mdan dekabrda 150,0 mln so'mgacha o'sdi (**+82%**). O'rtacha oylik o'sish ~5,6%. Eng sekin o'sish dekabrda (+2,6%). O'sishning asosiy sababi yangi obunalar oqimi: yil davomida 2025-yilda ulanganlar soni har chorakda ortib bordi.

### 5.3. Tariflar (Q3)

![Tariflar bo'yicha churn](../charts/02_churn_by_plan.png)

| Tarif | Churn % | Daromad (so'm) |
|---|---|---|
| Oila Bundle | 11.27 | 273 921 000 |
| Uy Interneti 100 | 13.9 | 222 457 000 |
| Uy Interneti 200 | 13.22 | 173 329 000 |
| Mobil Premium | 14.15 | 145 198 000 |
| Mobil Standart | 23.16 | 143 658 000 |
| Mobil Cheksiz | 5.77 | 125 556 000 |
| Uy Interneti 50 | 25.81 | 118 762 000 |
| Mobil Start | 23.75 | 64 394 000 |
| Biznes Mobil | 13.41 | 61 197 000 |
| TV Paket | 25.6 | 49 029 000 |

Asosiy kuzatuvlar:
- **Oila Bundle** eng katta daromad keltiradi (~19,9%) va churn si past (11,3%). Mijoz bir nechta xizmatga bog'langanda ketish ehtimoli kamayadi.
- **Mobil Cheksiz** churn si eng past (**5,8%**): premium mijozlar sodiqroq.
- **Uy Interneti 50 (25,8%)**, **TV Paket (25,6%)**, **Mobil Start (23,8%)** va **Mobil Standart (23,2%)** da churn eng yuqori. Bular arzon, "kirish" tariflari.

Tarif turi bo'yicha daromad ulushi: Bundle 19.9%, Internet 37.4%, Mobile 39.2%, TV 3.6%.

![Tarif turi bo'yicha daromad](../charts/07_revenue_by_plan_type.png)

### 5.4. Churn: kim va nega ketadi (Q4, Q5, Q7)

![Bekor qilish sabablari](../charts/04_cancel_reasons.png)

Bekor qilish sabablari (338 ta obuna):
1. Narx qimmat: 93 ta (27,5%)
2. Tarmoq sifati: 76 ta (22,5%)
3. Raqobatchi taklifi: 61 ta (18,0%)
4. Xizmat ko'rsatish sifati: 42 ta (12,4%)
5. Ko'chib ketish: 37 ta (10,9%)
6. Boshqa: 29 ta (8,6%)

**Narx va tarmoq sifati** birgalikda ketishlarning yarmini (50%) tashkil qiladi.

Jalb qilish kanali bo'yicha churn: **Reklama 24,6%**, Offis 17,6%, Onlayn 17,3%, **Do'st tavsiyasi 15,2%**. Reklama orqali kelgan mijozlar eng beqaror, tavsiya orqali kelganlar eng sodiq.

Segment bo'yicha: Individual 19,6%, Business 14,1%. Biznes mijozlar barqarorroq va ARPU si yuqori (135 958 so'm, Individual: 96 928 so'm).

![Viloyatlar bo'yicha churn](../charts/03_churn_by_region.png)

Viloyatlar bo'yicha churn 12-22% oralig'ida (Toshkent viloyati 22,5%, Buxoro 21,9%, Samarqand 21,6%, Toshkent shahri 21,3%). Farqlar katta emas; Sirdaryo kabi kichik viloyatlarda obunalar soni oz bo'lgani uchun foizlar ishonchsizroq.

**Kohort tahlili (Q7):** 2023-Q1 da ulangan obunalarning faqat 51,0% i saqlanib qolgan, 2024-Q4 kohortida 82,9%, 2025-Q4 da 99,6% (hali yangi). Ya'ni obuna qancha uzoq bo'lsa, ketish ehtimoli yig'iladi. Oylik churn 2025-yilda 0,68% dan 2,19% gacha o'zgargan, o'rtachasi **~1,49%**.

### 5.5. Mamnunlik va churn (Q12)

![Mamnunlik va churn](../charts/05_satisfaction_vs_churn.png)

Qo'llab-quvvatlashga murojaat qilib, o'rtacha bahosi **past (1-2,5)** bo'lgan mijozlarning **19,0%** i ketgan, bahosi o'rta yoki yuqori bo'lganlarda bu 12-13%. Ya'ni norozi mijozlar ~1,5 baravar ko'proq ketadi. Qiziq: murojaatlar *soni* o'zi churn ni bashorat qilmadi (12-16%), muhimi murojaat *sifati* va natijasi.

### 5.6. To'lovlar (Q11)

![To'lov usullari](../charts/06_payment_methods.png)

| Usul | Muvaffaqiyatsiz % | Kechikkan % |
|---|---|---|
| Karta | 7.77 | 8.55 |
| Click | 4.87 | 7.44 |
| Payme | 3.91 | 6.84 |
| Bank o'tkazma | 2.88 | 11.81 |
| Naqd pul | 1.71 | 5.31 |

- **Bank kartasi** orqali to'lovlar eng ko'p muvaffaqiyatsiz bo'ladi (7,8%), naqd pulda eng kam (1,7%).
- **Bank o'tkazmasi** eng ko'p kechikadi (11,8%), asosan biznes mijozlarda.

### 5.7. Mijozlar qiymati va Pareto (Q9, Q13, Q15)

- Eng yirik **10% mijoz** daromadning **28.46%** ini, **20%** mijoz esa **47.57%** ini beradi. Daromad klassik 80/20 qoidasidan ko'ra tekisroq taqsimlangan.
- Q13 mijozlarni VIP, Sodiq, Standart, Xavf ostida va Ketgan guruhlarga ajratadi. "Xavf ostida" guruhi: mamnunligi 2,5 dan past yoki 3 va undan ko'p muvaffaqiyatsiz to'lovi bor faol mijozlar.
- Q15 da CLV (ARPU / oylik churn) tarif turlari bo'yicha hisoblanadi; Bundle va Internet obunalari eng yuqori umr bo'yi qiymatga ega.

### 5.8. Foydalanish va upsell (Q10)

Mobil tariflarda oylarning taxminan **11-13%** ida mijoz internet limitidan oshib ketadi, o'rtacha limit ishlatilishi esa ~63-66%. Limitdan oshganlar uchun hisoblangan qo'shimcha to'lovlar (overage) ~30 501 000 so'm. Q10b so'rovi oxirgi 6 oyda kamida 3 marta limitdan oshgan faol obunalarni topadi: ularga yuqori tarif taklif qilish mantiqli. Q10c esa limitning 30% dan kamini ishlatadiganlarni topadi: ularga arzonroq tarif berilmasa, narx tufayli ketishi mumkin.

## 6. Tavsiyalar

1. **Bundle ni targ'ib qilish.** Oila Bundle eng ko'p daromad va past churn beradi; arzon tarifdagi mijozlarni bundle ga o'tkazish aksiyasini o'tkazish.
2. **Kirish tariflarida saqlash dasturi.** Uy Interneti 50, TV Paket, Mobil Start va Standart da churn 23-26%. 3-6 oydan keyin chegirma yoki bonus berish.
3. **Narx sababli ketishlarni kamaytirish.** Ketayotgan mijozga bekor qilishdan oldin arzonroq tarif yoki chegirma taklif qilish (Q10c ro'yxati asosida).
4. **Reklama kanalini qayta ko'rib chiqish.** Reklama orqali kelganlar 24,6% ketadi; "do'stni taklif qil" dasturini kuchaytirish (15,2%).
5. **Karta to'lovlarini yaxshilash.** Muvaffaqiyatsiz to'lovlar ~63 mln so'm yo'qotdi; avtomatik qayta urinish va muqobil to'lov usuli (Payme/Click) taklif qilish.
6. **Norozi mijozlar bilan ishlash.** Bahosi 2,5 dan past mijozlarga operator qo'ng'irog'i yoki kompensatsiya.
7. **Upsell.** Limitdan tez-tez oshadigan mijozlarga yuqori tarif taklif qilish (Q10b).

## 7. Cheklovlar

- Ma'lumotlar sintetik, shuning uchun aniq raqamlar real kompaniyaga ko'chirilmaydi, lekin usul ko'chiriladi.
- Korrelyatsiya sababiyatni isbotlamaydi (masalan, past mamnunlik va churn bog'liq, lekin yagona sabab emas).
- CLV modeli soddalashtirilgan (o'zgarmas churn faraz qilingan).
- Kichik viloyatlar va kichik guruhlarda foizlar ishonchsiz bo'lishi mumkin.
- Faqat 2025-yil to'lov va foydalanish ma'lumotlari mavjud.

## 8. Xulosa

Loyiha davomida telekom obunalari ma'lumotlar bazasi loyihalandi, 1200 mijoz va ~14 ming to'lov ustida 16 ta T-SQL so'rovi bajarildi. Asosiy xulosa: daromad yil davomida 82% o'sdi, lekin obunalarning **18.64%** i ketdi. Ketishning asosiy sabablari **narx** va **tarmoq sifati**, eng xavfli guruhlar esa arzon tariflar, reklama orqali kelgan mijozlar va past mamnunlik bildirganlar. Bundle va premium tariflar eng barqaror va foydali. Tavsiya etilgan choralar (saqlash dasturi, bundle targ'iboti, to'lov jarayonini yaxshilash, upsell) churn ni kamaytirib daromadni yanada oshirishi mumkin.

---

## Ilova A. Himoya uchun tayyor javoblar

**1. Nega aynan T-SQL / SQL Server?**
SQL Server korxonalarda keng ishlatiladi, T-SQL da oyna funksiyalari, CTE, PIVOT, saqlanadigan protseduralar bor va Power BI bilan oson ulanadi.

**2. Churn nima?**
Ma'lum davrda xizmatdan voz kechgan obunalar (yoki mijozlar) ulushi. Bu yerda `Cancelled` holatidagi obunalar / barcha obunalar.

**3. CTE nima va nega ishlatdingiz?**
`WITH` bilan yaratiladigan vaqtinchalik natija to'plami. Murakkab so'rovni bosqichlarga bo'lib, o'qilishini osonlashtiradi (masalan, Q3 da obunalar va daromad alohida hisoblab, keyin birlashtirilgan).

**4. LAG funksiyasi nima qiladi?**
Oldingi qatordagi qiymatni oladi. Oylik daromadni o'tgan oy bilan solishtirib, o'sish foizini topish uchun ishlatildi (Q2).

**5. ARPU va CLV nima?**
ARPU: bitta obunadan o'rtacha oylik daromad. CLV: mijoz butun umri davomida keltiradigan daromad = ARPU / oylik churn.

**6. Ma'lumotlar qayerdan olingan?**
Sintetik, Python (`tools/generate_data.py`) bilan, real qonuniyatlarga (churn, to'lov xatolari, limitdan oshish) o'xshatib yaratilgan. Bu o'quv loyihasi bo'lgani uchun shaxsiy ma'lumotlardan foydalanilmagan.

**7. Ma'lumot sifatini qanday tekshirdingiz?**
`09_data_quality_checks.sql`: status va end_date mosligi, dublikatlar, tugagan obunadan keyingi to'lovlar, NULL lar. Bundan tashqari jadvallarda PRIMARY KEY, FOREIGN KEY va CHECK cheklovlari bor.

**8. Natijalaringiz nima uchun muhim?**
Kompaniya qaysi tarif va kanalga e'tibor berishi, qaysi mijozlarni saqlab qolishi va to'lov jarayonida qancha daromad yo'qotayotganini ko'rsatadi.
