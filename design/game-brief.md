# Game Brief: Rüzgârdan Önce

## In your words
- "Çöl ortamı dramatik bir hikaye akışı olan hikayesi bir mobil oyun App Store için"
- "Kayıp birini aramak, savaş olmasın"
- "iz okuma"
- 6. Ne yapalım: "Kısa"
- Seçimleri: Rüzgârdan Önce · iz sürmek dedektif gibi · iz kaçınca hikâye değişsin

**Pitch:** Rüzgâr silmeden kardeşinin izlerini oku, neden gittiğini çöz. Okuyamadıkların hikâyesinden eksilir.

**Genre:** Dedektiflik + kum temizleme

**Controls:** Yalnızca parmak: ize dokun ve yürü, kumu süpür, anlamını seç. Fareyle de oynanır. *(guessed)*

**Question:** Silinen izler arasından seçip ne olduğunu çözmek, tek bölüm boyunca ilgi çekici mi?

**Hooks:** İpuçları gözünün önünde siliniyor. Birini okumak, diğerlerini kaybetmek demek.

**Intent:** soft or no failure (you said)

## Look and references
- Look: Alçak güneşte altın sarısı kum tepeleri, uzun mavi-mor gölgeler, sade siluetler. Rüzgâr yaklaştıkça renk kızıla döner. En net şey her zaman izdir. *(provisional)*
- Signature: Parmağın kumda gerçek bir oluk açar, kenarında kum birikir. *(guessed)*
- References: Return of the Obra Dinn (kanıttan sonuç çıkarma), A Little to the Left (nazik dokunma) *(guessed)*
- View: 2D · Camera: sabit, hafif yukarıdan tek sahne; ize gelince yaklaşır *(provisional)*. Her figür çizilir: emoji ve düz daire yok.

## First minute
Şafak, boş kamp, soğumuş ateş. Tek bir iz parlıyor. Dokunursun, siluetin oraya yürür. Kumu süpürdükçe ayak izleri çıkar, ne anlattıklarını seçersin ve bir hayalet siluet o anı canlandırır. Başını kaldırınca dört iz daha görürsün. İlk rüzgâr eser ve en uzaktaki silinmeye başlar. *(guessed)*

## Challenge
İlk iz rüzgârsızdır. Baskı yaklaşık birinci dakikada başlar; 5 izden 3 kadarına yetişirsin. Yanlış okuma hemen söylenmez, sonda ortaya çıkar. Kaçan iz geri gelmez, ama oyun durmaz. *(provisional)*

## Core loop
- Hangi ize koşacağını seç; diğerleri silinir
- Kumu süpür, izi ortaya çıkar
- Ne olduğunu yorumla, deftere geçsin
- Defterdekilerle Kerem'in hikâyesini tamamla, yönünü seç
- **Leads:** ipuçları, defter ve çözüm: dedektiflik · süpürme hissi: temizleme. Çelişki: temizlemede zaman baskısı olmaz, burada rüzgâr var

## Goal & fail state
- Küçük kardeşin Kerem'in neden ve nereye gittiğini çözüp doğru yöne git. *(provisional)*
- Yanlış yön ya da eksik bilgi başka bir son getirir. İki son var; ikisi de gerçekte olanı, kaçırdığın boşluklarla anlatır.

## Features
- [x] Parmakla kum süpürme ve ortaya çıkan 5 farklı iz
- [x] İzleri sırayla silen, görülen ve duyulan rüzgâr
- [x] Her iz için üç yorumdan birini seçme
- [x] Her an açılabilen defter
- [x] Boşluk doldurarak son çözüm ve yön seçimi
- [x] İki son, gerçekte olanın yeniden anlatımı ve baştan oynama
- [x] İstersen nereye bakacağını gösteren ipucu; cevabı söylemez

## Keep

## Avoid
- Savaş
- Uzun metin, "oyun bitti" ekranı, enerji ve bekleme sistemi

## Out of scope
- Diğer dört bölüm ve üçüncü son: grow it
- Şüphelilerle konuşma: add it as a feature
- App Store paketi: bu sürüm tarayıcıda çalışır, asıl oyun Godot'da yeniden yazılır

## Build order
1. Baştan sona tek bölüm: süpürme, okuma, rüzgâr, çözüm, iki son

---
**Kill condition:** İki ayardan sonra bile oyuncu kaçırdığı izi merak etmiyorsa bırak. *(guessed)*

**Who it's for / what they feel:** Kısa ve duygusal hikâye sevenler; "ona yetişebilirim" hissi. *(guessed)*

**Games you love / don't:**
