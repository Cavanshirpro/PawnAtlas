# Piyon Atlası

Qt 6, C++ ve Qt Quick Controls Material ile yazılmış çevrimdışı satranç uygulaması. Stockfish 19 ile oyun oynayabilir, tahtaya bir konum kurup motorun aday hamlelerini inceleyebilirsin.

## Derleme ve çalıştırma

Qt 6.5 veya üstü (Core, Quick, Quick Controls 2 ve Qt Quick Dialogs), C++20 derleyicisi ve CMake 3.21 veya üstü gerekir. Linux'ta Stockfish betiği ayrıca `curl`, `tar` ve `sha256sum` kullanır.

```sh
./scripts/install-stockfish.sh
cmake -S . -B build
cmake --build build --parallel
./build/piyon-atlas
```

Betik, Linux x86-64 ve ARM64 için resmi Stockfish 19 arşivini indirir, SHA-256 özetini doğrular ve motoru proje içindeki `engines/` dizinine kurar. Uygulama ilk açılışta buradaki veya sistemdeki Stockfish'i motor listesine alır.

## Oyun, motorlar ve analiz

- **Oyun** sekmesinde taş rengini seç, **Yeni oyun** düğmesine bas. Taşa ve gideceği kareye tıkla. **Motor Elo** alanına elle değer girebilirsin. Aralığı motor bildirir. **Tam güç** seçeneği Elo sınırını kaldırır.
- Başka bir motor eklemek için **Satranç motoru → Ekle** ile bilgisayarındaki çalıştırılabilir UCI dosyasını seç. Uygulama motoru doğrular ve dosya yolunu kaydeder. Açılır listeden motorlar arasında geçiş yapabilirsin.
- **Analiz** sekmesi mevcut tahtayı açar. **Konumu kur** ile taşları yerleştir, hamle sırasını ve varsa rok haklarını seç. Geçerken alma hedefini `e3` gibi bir kare olarak girebilirsin. **Konumu kullan** dizilimi doğrular.
- **İki rengi analiz et**, aynı taş dizilimini önce hamle sırası gelen renk için, ardından sıra diğer renkteymiş gibi arar. **Beyaz** ve **Siyah** sekmelerinden sonuçlara geç. Şah tehdit altındaysa sıra diğer renge verilemez; uygulama bu durumu sekmede bildirir.
- Motor MultiPV destekliyorsa her renk için üçe kadar aday bulunur. Hamlenin başladığı ve bittiği karedeki renkli noktalar sağdaki adayla eşleşir. Varış karesinde motorun bildirdiği kazanma yüzdesi, aday seçildiğinde de olası rakip yanıtı, devam yolu ve iki tarafın planları görünür. **Bu hamleyi dene** gerçek hamle sırasındaki adaylar için kullanılabilir.
- Kazanma yüzdesi, [Stockfish'in eşit güçlü motor oyunlarına dayanan WDL tahminidir](https://official-stockfish.github.io/docs/stockfish-wiki/Useful-data.html). WDL verisi göndermeyen motorlarda yüzde alanı boş kalır. Ayrıntılardaki konum skoru beyaz açısından gösterilir.
- Oyun ve analiz tahtasının altındaki oklarla veya hamle listesine tıklayarak geçmişte gezinebilirsin. **Sona** ile güncel konuma dönersin.
- Bir aday seçip **Devam yolunu izle** seçeneğine bas. Senaryo oynatıcısı motorun gönderdiği bütün geçerli hamleleri oynatır. Duraklatabilir, başa dönebilir veya kaydırıcıyla bir hamleye atlayabilirsin. **Analize dön** açık konumu ve sonuçları geri getirir.
- **Elo ayarla** ile Beyaz ve Siyah değerlerini ayrı ayrı gir. **Maçı oynat**, motorun her renkte kendi Elo ayarını kullanarak mevcut konumdan ya da seçtiğin aday hamleden başlayıp oyun sonucuna kadar oynamasını sağlar.
- Aday hamle analizi seçili motorun tam gücünü kullanır. Plan açıklamaları, aranan devam yolunun ilk 16 yarım hamlesinden çıkarılır. Elo ayarları motor maçındaki sonraki hamlelere uygulanır.

## Testler ve bağımlılıklar

```sh
ctest --test-dir build --output-on-failure
```

Testler satranç kurallarını, gerçek Stockfish bağlantısını, motor listesinin saklanmasını ve QML üzerinden oyun ile konum analizi akışını kapsar. Stockfish bulunamazsa motor gerektiren testler atlanır.

- [Stockfish 19 ve kaynak kodu](https://github.com/official-stockfish/Stockfish/releases/tag/sf_19) · GPLv3, ayrı bir süreç olarak çalışır.
- [chess-library](https://github.com/Disservin/chess-library/tree/e6ef6b7a54a38534864f4cdafe8354162cd3e23e) · MIT, sürümü `third_party/chess-library/` altında sabitlenmiştir.
