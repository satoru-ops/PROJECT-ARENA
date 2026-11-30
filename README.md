# PROJECT ARENA — Android prototype v0.2.0

Bu paket, Mobile Legends benzeri bir oyunun **özgün varlıklarla hazırlanmış ilk oynanabilir prototipidir**. Tam oyun değildir.

## Bu sürümde
- 3D arena, üç koridor görünümü ve basit orman alanları
- Oyuncu hareketi (ekran yön tuşları ve klavye)
- Beş rakip kahraman ve dört dost bot
- Yakın saldırı, Q tek hedef yeteneği, E alan yeteneği
- Altın, deneyim ve seviye göstergesi
- Basit minyon dalgaları ve kule görselleri
- Android APK için GitHub Actions iş akışı

## Gereksinim
Godot 4.3. İlk olarak bilgisayarda Godot ile projeyi açıp çalıştırmak en sağlıklı kontroldür. Bu ortamda Android derlemesi doğrulanmış değildir.

## GitHub'a yükleme
1. ZIP'i aç.
2. İçindeki `ProjectArena` klasörünün **içindeki dosyaları** GitHub deposunun ana dizinine yükle.
3. GitHub deposunda Actions sekmesine gir.
4. `Build Android APK` iş akışını seçip `Run workflow` düğmesine bas.
5. İşlem başarılı olursa çalıştırma sayfasındaki Artifacts bölümünden APK'yı indir.

## Sürüm ve güncelleme
Workflow her çalıştırmada `versionCode` değerini GitHub Actions `run_number` ile belirler. `versionName` değerini `project.godot` içindeki `config/version` alanından değiştiririz.
Android'de eski uygulamanın üzerine kurulum için paket kimliği ve imza anahtarı aynı kalmalıdır. Bu başlangıç workflow'u test amaçlı APK üretir; kalıcı dağıtım imzası için daha sonra güvenli keystore ayarı eklenmelidir.

## Henüz tamamlanmayanlar
Gerçek MOBA seviyesinde kule hedefleme/hasar, minyon çatışmaları, mağaza ve eşya etkileri, 20 kahraman, kahraman seçimi, maç kazanma-kaybetme koşulları, çevrimiçi oyun, animasyonlar ve optimize edilmiş sanatsal modeller henüz yoktur. Bunlar sonraki geliştirme aşamalarıdır.
