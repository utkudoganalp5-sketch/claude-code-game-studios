# Game Concept: Rüzgârdan Önce

*Created: 2026-12-27*
*Status: Draft*

> *(tahmin)* işaretli kısımlar kullanıcı tarafından söylenmedi, öneri olarak yazıldı.
> Bölüm başlıkları, stüdyo araçları okuyabilsin diye İngilizce bırakıldı.

**Kullanıcının kendi sözleri:** "Çöl ortamı dramatik bir hikaye akışı olan hikayesi bir mobil oyun
App Store için" · "Kayıp birini aramak, savaş olmasın"

---

## Elevator Pitch

> Çölde kaybolan kardeşinin ayak izlerini okuyarak onu aradığın kısa bir hikâye oyunu. Rüzgâr izleri
> siliyor: hepsine yetişemezsin ve kaçırdıkların onun hikâyesinden eksilir.

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | Hikâye odaklı keşif, hafif dedektiflik/bulmaca |
| **Platform** | Mobil: iPhone (App Store), dikey ekran, tek el |
| **Target Audience** | Hikâye ve keşif sevenler (bkz. Target Player Profile) |
| **Player Count** | Tek oyunculu |
| **Session Length** | Bölüm başına yaklaşık 5 dakika; tamamı 20-30 dakika |
| **Monetization** | Henüz karar verilmedi; enerji/can sistemi olmayacak |
| **Estimated Scope** | Small (2–3 months, solo) *(tahmin)* |
| **Comparable Titles** | Araştırılmadı |

---

## Core Fantasy

Kuma bakıp başkalarının göremediğini gören bir iz sürücüsün. Bir ayak izinden kardeşinin korkusunu,
yorgunluğunu ve kararını okursun. Verilen his: "Ona yetişebilirim." Altında yatan soru ise: "Onu
gerçekten tanıyor muydum?"

**Konu *(tahmin)*:** Kardeşin bir gece kampı terk etmiş. Sabah izlerini bulursun, ama fırtına
yaklaşıyordur. İzler ilerledikçe asıl soru "nerede?" olmaktan çıkar, "neden gitti?" olur.

---

## Unique Hook

Bir iz sürme oyunu gibi, **ama ipuçları gözünün önünde siliniyor** ve okuyamadığın her iz, kardeşinin
hikâyesinden kalıcı olarak eksiliyor. Hangi ize bakacağını seçmek, hangi gerçeği kaybedeceğini de
seçmektir.

---

## Player Experience Analysis (MDA Framework)

### Target Aesthetics (What the player FEELS)

| Aesthetic | Priority | How We Deliver It |
| ---- | ---- | ---- |
| **Narrative** | 1 | İzlerle anlatılan hikâye, 3 farklı son |
| **Discovery** | 2 | Kumu aralayıp izi bulmak, olanları çözmek |
| **Sensation** | 3 | Kumun dokunma hissi, rüzgâr sesi, değişen ışık |
| **Challenge** | 4 | Kısıtlı zamanda doğru izi seçmek ve doğru yorumlamak |
| **Fantasy** | 5 | Usta iz sürücü olmak |
| **Submission** | N/A | |
| **Expression** | N/A | |
| **Fellowship** | N/A | |

### Key Dynamics (Emergent player behaviors)
- Oyuncu rüzgâra bakıp hangi izin önce silineceğini hesaplar.
- İzleri karşılaştırıp kendi teorisini kurar, sonraki bölümde sınar.
- Kaçırdığı izleri merak edip oyunu yeniden oynar.

### Core Mechanics (Systems we build)
1. **Kum aralama:** Parmakla süpürerek izi ortaya çıkarma.
2. **İz okuma:** Derinlik, aralık ve biçimden sonuç çıkarma (koşuyordu, yaralıydı, yalnız değildi).
3. **Rüzgâr:** Bölgedeki izleri zamanla silen, görülen ve duyulan sayaç.
4. **Hikâye hafızası:** Okunan ve kaçırılan izleri tutar, sonraki bölümleri ve sonu belirler.

---

## Player Motivation Profile

### Primary Psychological Needs Served

| Need | How This Game Satisfies It | Strength |
| ---- | ---- | ---- |
| **Autonomy** | Neyi okuyacağını ve hangi yöne gideceğini oyuncu seçer | Core |
| **Competence** | İz okumayı öğrenir; geç bölümlerde yardımsız anlar | Supporting |
| **Relatedness** | Kardeşini, geride bıraktıklarından tanır | Core |

### Player Type Appeal (Bartle Taxonomy)

- [ ] **Achievers**: Hedef değil; yalnızca tüm sonları görmek isteyenlere hitap eder.
- [x] **Explorers**: İpucu bulma, olanları çözme, kaçırılanları merak etme.
- [ ] **Socializers**: Hedef değil.
- [ ] **Killers/Competitors**: Hedef değil.

Quantic Foundry modeline göre asıl çekim hikâye ve keşif motivasyonlarınadır.

### Flow State Design

- **Onboarding curve**: İlk bölümde rüzgâr yoktur; oyuncu önce aralamayı, sonra okumayı öğrenir.
- **Difficulty scaling**: Rüzgâr hızlanır, izler belirsizleşir ve üst üste biner.
- **Feedback clarity**: Doğru okunan iz, kısa bir hayalet siluetle canlanır.
- **Recovery from failure**: "Oyun bitti" yoktur; oyuncu eksik bilgiyle devam eder.

---

## Core Loop

### Moment-to-Moment (30 seconds)
İz bul, kumu arala, oku. Tatmin "anladım!" anından gelir: derin ve seyrek adımlar koşmayı, sürüklenen
bir ayak yaralanmayı anlatır.

### Short-Term (5-15 minutes)
Bir bölüm yaklaşık 5 dakikadır. Alanda 4-5 ipucu vardır, ama rüzgâr hepsine izin vermez. Oyuncu
hangilerini okuyacağını seçer, bir sonuca varır ve yönünü belirler.

### Session-Level (30-120 minutes)
Hedef bilerek bu aralığın altındadır: 5 bölüm, toplam 20-30 dakika. Her bölüm sonu doğal bir mola
yeridir ve yeni bir soru bırakır.

### Long-Term Progression
Güç ya da seviye yoktur; bilgi birikir. Okunan izler 3 sondan birine götürür. Hikâye sonlandığında
oyun biter.

### Retention Hooks
- **Curiosity**: Kardeşin neden gitti? Kaçırdığım iz ne söylüyordu?
- **Investment**: Kardeşle kurulan bağ
- **Social**: Yok
- **Mastery**: İzleri daha hızlı ve doğru okumak

---

## Game Pillars

### Pillar 1: İzler Konuşur
Hikâye uzun yazılarla değil, izlerle anlatılır.

*Design test*: Açıklama metni mi, yeni bir iz mi? **Yeni iz.**

### Pillar 2: Her Şeye Yetişemezsin
Her seçim bir şeyi geride bırakır.

*Design test*: Bütün ipuçlarını okutmak mı, seçtirmek mi? **Seçtirmek.**

### Pillar 3: Kayıp da Hikâyedir
"Oyun bitti" ekranı yoktur; eksik bilginin de bir anlamı vardır.

*Design test*: Hatayı cezalandırmak mı, sonuca dönüştürmek mi? **Sonuca dönüştürmek.**

### Pillar 4: Küçük ama Tamam
Az içerik, bitmiş kalite.

*Design test*: Yeni bölüm mü, mevcut bölümü cilalamak mı? **Cilalamak.**

### Anti-Pillars (What This Game Is NOT)

- **NOT savaş**: Kullanıcı istemiyor; "Kayıp da Hikâyedir" ilkesinin hüznünü bozar.
- **NOT açık dünya**: "Küçük ama Tamam" ilkesini bozar.
- **NOT uzun diyalog**: "İzler Konuşur" ilkesinin önüne geçer.
- **NOT can veya enerji sistemi**: Kaybı hikâyeden çıkarıp bekleme süresine çevirir.

---

## Visual Identity Anchor

**Yön: Uzun Gölgeler *(tahmin)***

**Tek kural:** Ekranda en net şey her zaman iz olmalı.

- **Boşluk anlatır:** Geniş kum alanları yalnızlığı taşır. *Sınama: süs eklemek mi, boş bırakmak mı?
  Boş bırakmak.*
- **Siluet yeter:** Karakterler ve nesneler sade siluettir. *Sınama: ayrıntı mı, okunaklı biçim mi?
  Okunaklı biçim.*
- **Gölge yol gösterir:** Alçak ışık izleri belirginleştirir. *Sınama: ok işareti mi, gölge mi?
  Gölge.*

**Renk yaklaşımı:** Hikâye ilerledikçe altın sarısından kızıla, sonra gece mavisine döner. Okunabilir
izler renkle birlikte biçim ve gölgeyle de ayrılır; bilgi yalnızca renge bırakılmaz.

---

## Inspiration and References

Kullanıcı henüz örnek oyun, film ya da kitap belirtmedi. `/art-bible` öncesinde doldurulmalı.

---

## Target Player Profile

*(Bu tablo tahmindir, araştırılmadı.)*

| Attribute | Detail |
| ---- | ---- |
| **Age range** | 16 ve üzeri |
| **Gaming experience** | Az oynayan ya da orta düzey |
| **Time availability** | 5-10 dakikalık molalar veya tek bir akşam |
| **Platform preference** | iPhone |
| **Current games they play** | Araştırılmadı |
| **What they're looking for** | Kısa, duygusal ve tamamlanabilen bir hikâye |
| **What would turn them away** | Uzun metin, bekleme süresi, oyunu bölen reklam |

---

## Technical Considerations

| Consideration | Assessment |
| ---- | ---- |
| **Recommended Engine** | Kullanıcının tercihi: Unreal Engine 5. Sürüm ve kurulum `/setup-engine` ile belirlenecek |
| **Key Technical Challenges** | Dokunmayla açılan kum, izlerin küçük ekranda okunması, telefonda boyut ve performans |
| **Art Style** | 2B görünüm, sade siluetler |
| **Art Pipeline Complexity** | Low-Medium (basit özel 2B) |
| **Audio Needs** | Moderate: rüzgâr oynanış bilgisi taşır; sesin görsel karşılığı da olmalı |
| **Networking** | None |
| **Content Volume** | 5 bölüm, 20-25 ipucu, 3 son, 20-30 dakika |
| **Procedural Systems** | Yok; bütün izler elle yerleştirilir |

---

## Risks and Open Questions

### Design Risks
- İz okuma tekrara düşebilir; her bölüm yeni bir iz türü getirmeli.
- Rüzgâr baskısı, dedektif gibi düşünme hissini aceleye çevirebilir.
- Oyuncu bir şey kaçırdığını fark etmezse kaybın duygusu oluşmaz.

### Technical Risks
- Unreal Engine 5'in iPhone'daki uygulama boyutu, pil kullanımı ve performansı denenmedi.
- iOS derlemesi için Mac veya bulut derleme hizmeti gerekir.
- Teknik uygunluk değerlendirilmedi (TD-FEASIBILITY, lean modda atlandı).

### Market Risks
- Kısa ve tek seferlik bir oyunun geliri belirsiz (araştırılmadı).
- App Store'da fark edilmek zor olabilir (araştırılmadı).

### Scope Risks
- Kullanıcının hedefi haftalar; tam sürümün tahmini 2-3 ay. Süre kesinse küçültülmüş sürüm yayınlanır.
- İlk oyun: motoru öğrenmek ve App Store süreci ek zaman alır.
- Kapsam ayrıca incelenmedi (PR-SCOPE, lean modda atlandı).

### Open Questions
- İz okumak eğlenceli mi? `/prototype` ile sınanacak.
- Rüzgâr ne kadar hızlı olmalı? Prototipte farklı hızlar denenecek.
- Üç son neler ve hangi izlere bağlı? Hikâye tasarımında belirlenecek.
- Oyun ücretli mi, ücretsiz mi olacak? Oynanabilir bölümden sonra karar verilecek.

---

## MVP Definition

**Core hypothesis**: Oyuncular, silinen izler arasından seçim yapıp ne olduğunu çözmeyi tek bölüm
boyunca ilgi çekici bulur ve kaçırdıkları izi merak eder.

**Required for MVP**:
1. Parmakla kum aralama ve iz okuma
2. İzleri silen rüzgâr
3. Tek bölüm, 5 ipucu, okunan izlere göre 2 farklı sonuç

**Explicitly NOT in MVP** (defer to later):
- Diğer bölümler ve sonların tamamı
- Son görseller, müzik, menüler
- App Store ve ödeme entegrasyonu

### Scope Tiers (if budget/time shrinks)

*(Süreler tahmindir, tek kişi içindir.)*

| Tier | Content | Features | Timeline |
| ---- | ---- | ---- | ---- |
| **MVP** | 1 bölüm, 5 ipucu | Kum, iz okuma, rüzgâr, 2 sonuç | 1-2 hafta |
| **Vertical Slice** | 1 cilalı bölüm | MVP + son görsel ve ses kalitesi | 3-4 hafta |
| **Küçültülmüş sürüm** | 3 bölüm, 2 son | Bütün temel sistemler, yayınlanabilir | 6-8 hafta |
| **Full Vision** | 5 bölüm, 3 son | Hepsi, cilalı | 2-3 ay |

---

## Next Steps

- [ ] `/prototype` ile iz okuma mekaniğini sına
- [ ] `/setup-engine` ile Unreal Engine 5'i yapılandır
- [ ] `/art-bible` ile görsel kimliği yaz
- [ ] `/design-review design/gdd/game-concept.md`
- [ ] `/map-systems`, ardından her sistem için `/design-system`
- [ ] `/create-architecture` → `/architecture-decision` → `/architecture-review`
- [ ] `/vertical-slice` (isteğe bağlı), `/gate-check`
