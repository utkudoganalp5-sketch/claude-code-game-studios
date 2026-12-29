# Sessiz Rehberlik ve Keşif

*Durum: yapıldı · Sütunlar: İzler Konuşur, Kayıp da Hikâyedir*

## Overview

Oyunun oyuncuyla konuşma biçimi. Oyun önce susar, oyuncu dener. Yardım, ödül ve kolaylık yalnızca
gerektiğinde, çoğunlukla sözsüz gelir. Beş parça: geciken ipucu, sessiz merhamet, içinden geçilen darbe,
gömülü oyuncaklar, sonucu gösteren alevler.

## Player Fantasy

"Bunu kendim buldum." Kimse ne olduğunu anlatmaz; oyuncu izden, ışıktan ve denemekten öğrenir.

## Dayanak

- INSIDE (Apple Design Award 2018): Apple sunumunda başta öğretici olmadığı özellikle anılır → ipucu ancak takılınca.
- Alto's Odyssey (Apple Design Award 2018): ipucunu yeri gelince, oynarken verir → ipucu bulunduğu yere bağlı.

Yalnızca ilkeler örnek alındı; hiçbir oyunun sahnesi, karakteri veya bulmacası kullanılmadı.

## Detailed Rules

1. **Tekrarlayan ipucu** (`HintKeeper`): ilerleyen oyuncu ipucu duymaz. `PATIENCE` saniye ilerleyemeyen ya da ölen oyuncuya
   anlatıcı yol gösterir, takılma sürdükçe her `AGAIN` saniyede yeniden söyler. Hiç kıpırdamayana en çok `IDLE_TURNS` kez.
   Ne söyleneceğini yer belirler: `chapter_N.json` → `guide` her engelin ipucunu tutar. Sıra: o anın ipucu, önerilmiş ipucu,
   geride okunmamış iz, yerin ipucu; birden çoksa her seferinde sıradaki. Hiçbiri yoksa hedef yeniden görünür.
   Tahmin edilemeyecek kurallar (`AT_ONCE`) beklemez, ilk gerektiği an söylenir: yavaş geç, ışıkta vur, altından yuvarlan. Gölge dövüşü üç anı hemen söyler: tuttu, karanlıkta vurdun, ışık söndü.
2. **Sessiz merhamet** (`Mercy`): aynı kayıt noktasında tekrar ölünürse düşman yavaşlar, darbesini daha uzun
   belli eder; yarı yoldan sonra kahraman bir darbe fazla kaldırır. Oyuncuya söylenmez, sonraki kayıt noktasında sıfırlanır.
3. **İçinden geçilen darbe:** darbe indiği anda yuvarlanan oyuncu yaralanmaz, dünya kısa an yavaşlar,
   düşman daha uzun açık kalır. Düşman yine yalnızca ışıkta yaralanır.
4. **Gömülü oyuncaklar** (`Keepsake`): Eli'nin oyduğu 12 tahta hayvan, her bölümde iki tane: biri büyük, biri küçük,
   kardeşler gibi. Yaklaşınca parıldar, asayla çıkarılır. Hiçbir yerde anlatılmaz ya da işaretlenmez. Bulunanlar durdurma
   ekranında ve ana ekrandaki kampta dizilir. Yeni oyun onları silmez.
5. **Alevler:** bölüm sonunda puan yazmaz; Eli'nin belleği yanan ve sönük alevlerle görünür.
6. **Durdurma ekranı** olanı biteni anlatmaz: kısa hedef, üç düğme, bulunan oyuncaklar.
7. Bölüm listesinden yeniden başlanan bölümün izleri baştan okunur; öğrenilmiş gerçekler kalır.

## Formulas

`ease = clamp((ölüm - FROM) / (FULL - FROM), 0, 1)`, FROM 2, FULL 5.
Düşman: hız × lerp(1, 0.8, ease) · hazırlanma × lerp(1, 1.35, ease) · toparlanma × lerp(1, 1.3, ease). `ease ≥ 0.5` → +1 can.

## Edge Cases

- Yanlış okunan izin uyarısı ("bu köprü yalan söylüyor") beklemez: sonuç, neden olmadan anlaşılmaz.
- Asa sesi Susuzları uyandırır: uyuyanların yanındaki oyuncak bilinçli bir risktir.
- Ağır çekim sırasında bölümden çıkılırsa zaman normale döner.
- Kayıtta bilinmeyen oyuncak adı atılır.

## Dependencies

`Chapter`, `SaveStore`, `SusuzBrain`, `Player`, `TitleStage`; veriler `assets/data/chapter_N.json` → `keepsakes`, `hints`, `goals`.

## Tuning Knobs

`HintKeeper.PATIENCE` 9 s, `PATIENCE_PLACE` 14 s, `AGAIN` 16 s · `ShadowSelf.stun_time` 2.6 s, `gentle_stun`, `gentle_delay` · `Mercy.FROM/FULL` · `SusuzTuning.off_balance` 0.7 s · `Chapter.SLIP_SCALE` 0.35, `SLIP_TIME` 0.24 s · `Keepsake.glint_reach` 330 px

## Acceptance Criteria

- İlerleyen oyuncu `AT_ONCE` dışında ipucu duymaz; 9 s takılan veya ölen duyar ve takıldıkça yeniden duyar; her ipucu seslidir (`tests/unit/core/quiet_guidance_test.gd`).
- 12 oyuncağın hepsine ulaşılır ve asayla çıkarılır (`tests/integration/keepsakes.gd`).
- Durdurma ekranında hikâye bilgisi yoktur (`production/qa/evidence/quiet/`).
